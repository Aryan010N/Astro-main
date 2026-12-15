'use client';

import React, { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import {
  Table,
  Button,
  Tag,
  Space,
  Card,
  Typography,
  Modal,
  Input,
  message,
  Switch,
} from 'antd';
import {
  FlagOutlined,
  DeleteOutlined,
  ArrowLeftOutlined,
  StarFilled,
} from '@ant-design/icons';
import { api } from '../../lib/api';

const { Title, Text } = Typography;
const { TextArea } = Input;

export default function ReviewsModerationPage() {
  const router = useRouter();
  const [loading, setLoading] = useState(true);
  const [reviews, setReviews] = useState<any[]>([]);
  const [flaggedOnly, setFlaggedOnly] = useState(false);
  const [reasonModalOpen, setReasonModalOpen] = useState(false);
  const [selectedReview, setSelectedReview] = useState<any | null>(null);
  const [modalAction, setModalAction] = useState<'flag' | 'remove'>('remove');
  const [reasonText, setReasonText] = useState('');
  const [actionLoading, setActionLoading] = useState(false);

  const fetchReviews = async (onlyFlagged = flaggedOnly) => {
    setLoading(true);
    try {
      const res = await api.get(`/admin/reviews?flaggedOnly=${onlyFlagged}`);
      setReviews(res.data || []);
    } catch (err: any) {
      message.error(err.response?.data?.message || 'Failed to load reviews');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    const token = localStorage.getItem('admin_access_token');
    if (!token) {
      router.push('/login');
      return;
    }
    fetchReviews();
  }, [router]);

  const handleConfirmAction = async () => {
    if (!selectedReview) return;
    setActionLoading(true);
    try {
      if (modalAction === 'flag') {
        await api.post(`/admin/reviews/${selectedReview.id}/flag`, {
          reason: reasonText || 'Flagged for review',
        });
        message.warning('Review flagged');
      } else {
        await api.delete(`/admin/reviews/${selectedReview.id}`, {
          params: { reason: reasonText || 'Removed by administrator' },
        });
        message.success('Review removed and expert rating recalculated');
      }
      setReasonModalOpen(false);
      setReasonText('');
      fetchReviews();
    } catch (err: any) {
      message.error(err.response?.data?.message || 'Action failed');
    } finally {
      setActionLoading(false);
    }
  };

  const columns = [
    {
      title: 'Expert',
      key: 'expert',
      render: (_: any, r: any) => (
        <Text strong style={{ color: '#F8F9FE' }}>
          {r.expert?.name || 'Unknown'}
        </Text>
      ),
    },
    {
      title: 'Seeker',
      key: 'user',
      render: (_: any, r: any) => (
        <Text style={{ color: '#9DA8D6' }}>
          {r.user?.name || r.user?.phoneNumber || 'Seeker'}
        </Text>
      ),
    },
    {
      title: 'Rating',
      dataIndex: 'rating',
      key: 'rating',
      render: (rating: number) => (
        <Tag color="gold">
          <StarFilled /> {rating}/5
        </Tag>
      ),
    },
    {
      title: 'Comment',
      dataIndex: 'comment',
      key: 'comment',
      render: (comment: string | null) => (
        <Text style={{ color: '#E2E8F0' }}>{comment || '—'}</Text>
      ),
    },
    {
      title: 'Status',
      key: 'status',
      render: (_: any, r: any) => (
        <Space>
          {r.isRemoved ? (
            <Tag color="red">REMOVED</Tag>
          ) : r.isFlagged ? (
            <Tag color="orange">FLAGGED</Tag>
          ) : (
            <Tag color="green">PUBLISHED</Tag>
          )}
        </Space>
      ),
    },
    {
      title: 'Actions',
      key: 'actions',
      render: (_: any, r: any) => (
        <Space>
          {!r.isFlagged && !r.isRemoved && (
            <Button
              size="small"
              icon={<FlagOutlined />}
              onClick={() => {
                setSelectedReview(r);
                setModalAction('flag');
                setReasonText('');
                setReasonModalOpen(true);
              }}
            >
              Flag
            </Button>
          )}
          {!r.isRemoved && (
            <Button
              size="small"
              danger
              icon={<DeleteOutlined />}
              onClick={() => {
                setSelectedReview(r);
                setModalAction('remove');
                setReasonText('');
                setReasonModalOpen(true);
              }}
            >
              Remove
            </Button>
          )}
        </Space>
      ),
    },
  ];

  return (
    <div style={{ minHeight: '100vh', backgroundColor: '#0C0E1E', padding: 32 }}>
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          marginBottom: 24,
        }}
      >
        <Space>
          <Button icon={<ArrowLeftOutlined />} onClick={() => router.push('/experts')}>
            Back to Experts
          </Button>
          <Title level={3} style={{ color: '#F8F9FE', margin: 0 }}>
            Review Moderation
          </Title>
        </Space>

        <Space>
          <Text style={{ color: '#9DA8D6' }}>Flagged Only:</Text>
          <Switch
            checked={flaggedOnly}
            onChange={(checked) => {
              setFlaggedOnly(checked);
              fetchReviews(checked);
            }}
          />
        </Space>
      </div>

      <Card style={{ backgroundColor: '#141733', border: '1px solid #2B3160' }}>
        <Table
          dataSource={reviews}
          columns={columns}
          rowKey="id"
          loading={loading}
          pagination={{ pageSize: 10 }}
        />
      </Card>

      <Modal
        title={modalAction === 'flag' ? 'Flag Review' : 'Remove Abusive Review'}
        open={reasonModalOpen}
        onCancel={() => setReasonModalOpen(false)}
        onOk={handleConfirmAction}
        confirmLoading={actionLoading}
        okText={modalAction === 'flag' ? 'Flag Review' : 'Remove & Recalculate Rating'}
        okButtonProps={{ danger: modalAction === 'remove' }}
      >
        <TextArea
          rows={3}
          placeholder="Enter moderation reason..."
          value={reasonText}
          onChange={(e) => setReasonText(e.target.value)}
        />
      </Modal>
    </div>
  );
}
