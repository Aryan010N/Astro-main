# Security Best Practices Review Report (`apps/backend`)

**Scope:** `apps/backend/src/wallet/`, `apps/backend/src/sessions/`  
**Date:** 2026-12-15  

## Executive Summary
An audit of the financial (`wallet`, `razorpay`, `webhooks`) and real-time consultation (`sessions`, `billing-engine`, `gateway`) modules identified **1 Critical**, **2 High**, **2 Medium**, and **1 Low** severity findings. The most urgent risks are an unguarded mock payment endpoint (`POST /wallet/simulate-payment`), a user-callable deduction endpoint (`POST /wallet/deduct`), and IDOR / missing participant authorization checks across `SessionsController` and `SessionsGateway`. All findings are remediated in this cycle.

---

## Critical Findings

### [SEC-01] Unguarded Mock Payment Endpoint Allows Free Wallet Credits
- **Location:** `apps/backend/src/wallet/wallet.controller.ts:72-80`, `apps/backend/src/wallet/wallet.service.ts:370-419`
- **Impact:** Any authenticated user can call `POST /wallet/simulate-payment` with `status: "captured"` to credit their own wallet without paying Razorpay.
- **Remediation:** Block `simulatePayment` in production (`NODE_ENV === 'production'`) and whenever `RazorpayService` is not in mock mode (`!this.razorpay.isMockModeEnabled()`), throwing `ForbiddenException`.

---

## High Findings

### [SEC-02] User-Accessible `POST /wallet/deduct` Endpoint
- **Location:** `apps/backend/src/wallet/wallet.controller.ts:56-70`
- **Impact:** Any authenticated user can invoke `POST /wallet/deduct` directly instead of deductions occurring solely via server-side `BillingEngineService` ticks.
- **Remediation:** Gate `POST /wallet/deduct` behind `NODE_ENV !== 'production'` (for E2E test compatibility) or require `UserRole.ADMIN` in production.

### [SEC-03] Missing Participant Authorization (IDOR) on Sessions REST & WebSocket Endpoints
- **Location:**
  - `apps/backend/src/sessions/sessions.controller.ts:67-97` (`getSession`, `getMessages`, `getSummary`, `endSession`)
  - `apps/backend/src/sessions/sessions.service.ts:201-236` (`rejectSession` missing expert ownership check), `385-440` (`endSession`), `505-545` (`getSessionDetails`, `getSessionMessages`, `getSessionSummary`)
  - `apps/backend/src/sessions/sessions.gateway.ts:197-249` (`session:join`, `session:reconnect`, `session:end`, `chat:message`)
- **Impact:** Any authenticated user who knows or guesses a `sessionId` can read private consultation messages, view billing summaries, join another user's session room, inject chat messages, or terminate active sessions. Additionally, any user could reject another expert's incoming session request.
- **Remediation:** Verify `session.userId === actorUserId || session.expert.userId === actorUserId` on all session read, join, message, reconnect, disconnect, and end operations (except `SYSTEM` automated termination), and verify `session.expert.userId === expertUserId` on `rejectSession`.

---

## Medium Findings

### [SEC-04] Presence Spoofing via Client-Supplied `expertId`
- **Location:** `apps/backend/src/sessions/sessions.gateway.ts:98-137` (`expert:register_presence`, `presence:set`)
- **Impact:** Any connected socket client could pass an arbitrary `expertId` to `presence:set` or `expert:register_presence` and force another expert `OFFLINE` or `ONLINE`.
- **Remediation:** Derive `expertId` exclusively from the authenticated socket's `userMeta.expertId` (resolved from `userId` in the database), rejecting requests if the user is not an expert or if a mismatched `expertId` is supplied.

### [SEC-05] Webhook Raw Body Fallback & Unvalidated Chat Message Length
- **Location:** `apps/backend/src/wallet/webhooks.controller.ts:34`, `apps/backend/src/sessions/sessions.service.ts:445-470`
- **Impact:** Falling back to `JSON.stringify(payload)` when `req.rawBody` is absent risks canonicalization mismatches in HMAC verification. Unbounded `chat:message` text allows oversized payloads.
- **Remediation:** Require `req.rawBody` in `WebhooksController` (since `rawBody: true` is configured in `main.ts`), and validate `text` is a non-empty string `<= 4000` characters in `sendMessage`.

---

## Low / Informational Findings

### [SEC-06] Default Fallback Secrets in Production
- **Location:** `apps/backend/src/wallet/razorpay.service.ts:35-37`
- **Impact:** Falling back to `placeholder_webhook_secret` in production would allow forged webhook signatures if environment variables were misconfigured.
- **Remediation:** Throw a startup error if `NODE_ENV === 'production'` and `RAZORPAY_WEBHOOK_SECRET` is missing or still set to a placeholder.
