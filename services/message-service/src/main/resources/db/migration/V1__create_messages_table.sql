CREATE TABLE messages (
                          id UUID NOT NULL,
                          body TEXT NOT NULL,
                          created_at TIMESTAMP(6) NOT NULL,
                          message_status VARCHAR(20) NOT NULL CHECK (message_status IN ('UNREAD', 'READ', 'ARCHIVED', 'DELETED')),
                          message_type VARCHAR(50) NOT NULL CHECK (message_type IN ('LAB_RESULT', 'REFILL_REQUEST', 'PATIENT_MESSAGE', 'RADIOLOGY_REPORT', 'REFERRAL')),
                          read_at TIMESTAMP(6),
                          recipient_provider_id UUID NOT NULL,
                          sender_name VARCHAR(100) NOT NULL,
                          subject VARCHAR(255) NOT NULL,
                          PRIMARY KEY (id)
);