module ReviewHelper
  REVIEW_NOTIFICATION_THRESHOLD = 10

  # SKStoreReviewController is OS-throttled, so rendering this on every
  # authenticated page load (once eligible) can't over-prompt the user.
  def review_prompt_tag
    return unless review_eligible?

    # native_review_tag ships in an upcoming ruby_native release (0.9.1 now);
    # respond_to? keeps it inert until then, with nothing to remove later.
    native_review_tag if respond_to?(:native_review_tag)
  end

  def review_eligible?
    current_user.present? &&
      Notification.where(source: current_user.sources).count >= REVIEW_NOTIFICATION_THRESHOLD
  end
end
