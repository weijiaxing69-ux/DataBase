-- Member 4 follow-up: auditable real-name reviews and one welcome coupon per registration.
-- Run after V1.4 bootstrap/seed, membership permissions, and the existing self-service migration.

CREATE TABLE IF NOT EXISTS membership_real_name_verification_event (
  verification_event_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  reviewer_account_id BIGINT UNSIGNED NOT NULL,
  previous_status VARCHAR(32) NOT NULL,
  reviewed_status VARCHAR(32) NOT NULL,
  note VARCHAR(500) NOT NULL,
  reviewed_at DATETIME(3) NOT NULL,
  PRIMARY KEY (verification_event_id),
  KEY ix_real_name_event_user_time (user_id, reviewed_at, verification_event_id),
  KEY ix_real_name_event_reviewer_time (reviewer_account_id, reviewed_at),
  CONSTRAINT ck_real_name_event_previous_status CHECK (previous_status IN ('unverified', 'verified', 'rejected')),
  CONSTRAINT ck_real_name_event_reviewed_status CHECK (reviewed_status IN ('verified', 'rejected')),
  CONSTRAINT ck_real_name_event_note CHECK (CHAR_LENGTH(TRIM(note)) > 0),
  CONSTRAINT fk_real_name_event_user FOREIGN KEY (user_id) REFERENCES app_user (user_id),
  CONSTRAINT fk_real_name_event_reviewer FOREIGN KEY (reviewer_account_id) REFERENCES sys_account (account_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS membership_registration_reward_rule (
  rule_code VARCHAR(64) NOT NULL,
  promotion_id BIGINT UNSIGNED NOT NULL,
  coupon_quantity INT UNSIGNED NOT NULL DEFAULT 1,
  is_active TINYINT UNSIGNED NOT NULL DEFAULT 1,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (rule_code),
  UNIQUE KEY uq_registration_reward_promotion (promotion_id),
  CONSTRAINT ck_registration_reward_quantity CHECK (coupon_quantity > 0),
  CONSTRAINT ck_registration_reward_active CHECK (is_active IN (0, 1)),
  CONSTRAINT fk_registration_reward_promotion FOREIGN KEY (promotion_id) REFERENCES promotion (promotion_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Course demonstration policy follows the common V1.4 coupon amounts: 3 off an order of 8.
-- It is global, one per account, and valid for 90 days. Replace or deactivate it for a different campaign.
INSERT INTO promotion (
  promotion_name, face_amount, minimum_spend, valid_from, valid_until,
  issue_limit, issued_count, per_user_limit, all_stations, redemption_rule,
  status, created_by, reviewed_by, reviewed_at, review_note
)
SELECT
  '新会员注册礼券（满8减3）', 3.00, 8.00, UTC_TIMESTAMP(3),
  DATE_ADD(UTC_TIMESTAMP(3), INTERVAL 90 DAY), 100000, 0, 1, 1,
  'registration_welcome_reward_v1: 注册成功后自动发放；全场站可用，订单满8元抵扣3元。',
  'active', admin.account_id, admin.account_id, UTC_TIMESTAMP(3), '课程项目新人券默认演示规则'
FROM (
  SELECT MIN(a.account_id) AS account_id
  FROM sys_account AS a
  JOIN sys_account_role AS ar ON ar.account_id = a.account_id
  JOIN sys_role AS r ON r.role_id = ar.role_id
  WHERE r.role_code = 'platform_admin'
) AS admin
WHERE admin.account_id IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM promotion AS p
    WHERE p.redemption_rule LIKE 'registration_welcome_reward_v1:%'
  );

INSERT INTO membership_registration_reward_rule (rule_code, promotion_id, coupon_quantity, is_active)
SELECT 'new_member_welcome', p.promotion_id, 1, 1
FROM promotion AS p
WHERE p.redemption_rule LIKE 'registration_welcome_reward_v1:%'
  AND NOT EXISTS (
    SELECT 1 FROM membership_registration_reward_rule AS r
    WHERE r.rule_code = 'new_member_welcome'
  )
ORDER BY p.promotion_id
LIMIT 1;
