# frozen_string_literal: true

# Processes member coverage selection and publishes the policy-created notification.
class HandleCoverageSelected
  include Interactor
  include Acapi::Notifiers

  def call
    enrollment = context.hbx_enrollment
    if !enrollment.is_shop?
      enrollment.hbx_enrollment_members.each(&:ivl_coverage_selected)
      record_transmission(enrollment) if publish_policy_created(enrollment)
    elsif enrollment.is_shop_sep?
      record_transmission(enrollment) if publish_policy_created(enrollment)
    end
  end

  private

  def record_transmission(enrollment)
    enrollment.update_attributes!(:published_to_bus_at => Time.now)
  end

  # Publishes the policy-created event, returning whether the publication was confirmed.
  # A failed publication is logged and swallowed so that coverage selection still completes.
  def publish_policy_created(enrollment)
    notify(
      HbxEnrollment::ENROLLMENT_CREATED_EVENT_NAME,
      { policy_id: enrollment.hbx_id }
    )

    true
  rescue StandardError => e
    Rails.logger.error("Policy-created publication was not confirmed for enrollment #{enrollment.hbx_id}: #{e.class}: #{e.message}")

    false
  end
end
