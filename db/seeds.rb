user = User.find_or_initialize_by(email_address: "user@example.com")
user.password = "password"
user.password_confirmation = "password"
user.save!
puts "Seeded user: #{user.email_address}"

admin = User.find_or_initialize_by(email_address: "admin@example.com")
admin.password = "password"
admin.password_confirmation = "password"
admin.admin = true
admin.save!
puts "Seeded admin: #{admin.email_address}"

user.sources.destroy_all
user.projects.destroy_all

ruby_native = user.projects.create!(name: "ruby native")
masilotti = user.projects.create!(name: "masilotti")

sources = {
  rn_issues: user.sources.create!(name: "Ruby Native Issues", project: ruby_native, parser_type: "github", signing_secret: "github_dev_issues"),
  rn_ci: user.sources.create!(name: "Ruby Native CI", project: ruby_native, parser_type: "github", signing_secret: "github_dev_ci"),
  cli: user.sources.create!(name: "CLI", parser_type: "cli"),
  rn_uptime: user.sources.create!(name: "Ruby Native Uptime", project: ruby_native, parser_type: "status_cake"),
  meetings: user.sources.create!(name: "Scheduled Meetings", project: masilotti, parser_type: "cal", signing_secret: "cal_dev_meetings"),
  rn_deploys: user.sources.create!(name: "Ruby Native Failed Deploys", project: ruby_native, parser_type: "hatchbox"),
  masilotti_payments: user.sources.create!(name: "Payments", project: masilotti, parser_type: "stripe", signing_secret: "whsec_dev_masilotti"),
  rn_payments: user.sources.create!(name: "Ruby Native Payments", project: ruby_native, parser_type: "stripe", signing_secret: "whsec_dev_rn")
}

webhook_seeds = {
  cli: [ [ "cli/deploy_done.json", 8.minutes.ago ] ],
  rn_uptime: [ [ "status_cake/site_down.txt", 12.minutes.ago ] ],
  meetings: [ [ "cal/booking_created.json", 30.minutes.ago ] ],
  rn_deploys: [ [ "hatchbox/deploy_failed.txt", 6.hours.ago ] ]
}

webhook_seeds.each do |source_key, entries|
  source = sources[source_key]

  entries.each do |fixture, received_at|
    body = File.read(Rails.root.join("db/seeds/webhooks", fixture))
    payload = fixture.end_with?(".json") ? JSON.parse(body) : Rack::Utils.parse_nested_query(body)
    result = source.parser.parse(payload)

    source.notifications.create!(
      title: result.title,
      body: result.body,
      url: result.url,
      received_at: received_at,
      pushed_at: received_at,
      raw_payload: body
    )
  end
end

puts "Seeded #{user.sources.count} sources with #{Notification.count} notifications"

# Demo user — curated data for marketing screenshots/videos.
# Idempotent: rebuilds projects/sources/notifications from scratch on every run,
# so timestamps stay fresh ("4 minutes ago", "2 hours ago") for new recordings.
demo = User.find_or_initialize_by(email_address: "demo@example.com")
demo.password = "password"
demo.password_confirmation = "password"
demo.save!
puts "Seeded demo: #{demo.email_address}"

demo.sources.destroy_all
demo.projects.destroy_all

demo_pageburst = demo.projects.create!(name: "pageburst")

demo_sources = {
  stripe:      demo.sources.create!(name: "Payments",          project: demo_pageburst, parser_type: "stripe", signing_secret: "whsec_demo_pb"),
  github:      demo.sources.create!(name: "GitHub Issues",     project: demo_pageburst, parser_type: "github", signing_secret: "github_demo_pb"),
  cal:         demo.sources.create!(name: "Calendar Bookings", project: demo_pageburst, parser_type: "cal", signing_secret: "cal_demo"),
  hatchbox:    demo.sources.create!(name: "Failed Deploys",    project: demo_pageburst, parser_type: "hatchbox"),
  status_cake: demo.sources.create!(name: "Uptime",            project: demo_pageburst, parser_type: "status_cake"),
  cli:         demo.sources.create!(name: "Claude Code",       project: demo_pageburst, parser_type: "cli")
}

demo_notifications = [
  { source: demo_sources[:stripe],      title: "Marcus Bell paid $29",                            body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_mb",     received_at: 3.minutes.ago },
  { source: demo_sources[:cli],         title: "Test suite green on main",                        body: "412 examples, 0 failures, 3 pending.",               url: nil,                                                    received_at: 6.minutes.ago },
  { source: demo_sources[:github],      title: "Issue opened: search results paginate wrong",     body: "Reported by @lily-okafor.",                          url: "https://github.com/pageburst/app/issues/142",          received_at: 14.minutes.ago },
  { source: demo_sources[:cli],         title: "Brakeman scan clean",                             body: "No new security warnings.",                          url: nil,                                                    received_at: 18.minutes.ago },
  { source: demo_sources[:stripe],      title: "Sara Chen paid $29",                              body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_sc",     received_at: 22.minutes.ago },
  { source: demo_sources[:cli],         title: "PR #145 reviewed",                                body: "Approved with 2 minor suggestions.",                 url: "https://github.com/pageburst/app/pull/145",            received_at: 32.minutes.ago },
  { source: demo_sources[:cli],         title: "Release notes drafted for v2.3",                  body: "Claude Code wrote the changelog. Ready to review.",  url: nil,                                                    received_at: 38.minutes.ago },
  { source: demo_sources[:stripe],      title: "Diego Morales paid $290",                         body: "Pageburst Pro. Annual plan.",                        url: "https://dashboard.stripe.com/payments/pi_demo_dm",     received_at: 47.minutes.ago },
  { source: demo_sources[:cli],         title: "Timezone backfill complete",                      body: "12,847 user rows updated in 4m 12s.",                url: nil,                                                    received_at: 52.minutes.ago },
  { source: demo_sources[:cal],         title: "Demo call booked for tomorrow at 2:00 PM",        body: "30-minute walkthrough with Ender Yurt.",             url: "https://app.cal.com/booking/abc123",                   received_at: 1.hour.ago },
  { source: demo_sources[:cli],         title: "Bundle audit clean",                              body: "All gems up to date. No CVEs reported.",             url: nil,                                                    received_at: 70.minutes.ago },
  { source: demo_sources[:github],      title: "Issue opened: CSV import drops quoted commas",    body: "Reported by @marcus-r.",                             url: "https://github.com/pageburst/app/issues/141",          received_at: 80.minutes.ago },
  { source: demo_sources[:stripe],      title: "Priya Raman paid $29",                            body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_pr",     received_at: 95.minutes.ago },
  { source: demo_sources[:cli],         title: "Migration drafted for subscription index",        body: "add_index :subscriptions, :status, ready to apply.", url: nil,                                                    received_at: 105.minutes.ago },
  { source: demo_sources[:stripe],      title: "Annika Schroeder paid $29",                       body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_as",     received_at: 2.hours.ago },
  { source: demo_sources[:cli],         title: "Slow query identified",                           body: "N+1 on DashboardController#show. Fix proposed in PR #147.", url: "https://github.com/pageburst/app/pull/147",     received_at: 130.minutes.ago },
  { source: demo_sources[:stripe],      title: "Tomás Vega paid $29",                             body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_tv",     received_at: 145.minutes.ago },
  { source: demo_sources[:cli],         title: "Stale branches cleaned up",                       body: "Deleted 18 merged branches from origin.",            url: nil,                                                    received_at: 165.minutes.ago },
  { source: demo_sources[:hatchbox],    title: "Deploy failed on pageburst.com",                  body: "NameError in PagesController#home.",                 url: "https://app.hatchbox.io/applications/123/deploys/456", received_at: 3.hours.ago },
  { source: demo_sources[:cli],         title: "PR opened: refactor billing calculator",          body: "7 files changed, 84 additions, 112 deletions.",      url: "https://github.com/pageburst/app/pull/146",            received_at: 200.minutes.ago },
  { source: demo_sources[:github],      title: "Issue opened: 500 on /reports with empty range",  body: "Reported by @samira-g.",                             url: "https://github.com/pageburst/app/issues/140",          received_at: 220.minutes.ago },
  { source: demo_sources[:stripe],      title: "Hiro Tanaka paid $290",                           body: "Pageburst Pro. Annual plan.",                        url: "https://dashboard.stripe.com/payments/pi_demo_ht",     received_at: 4.hours.ago },
  { source: demo_sources[:cli],         title: "Coverage report ready",                           body: "Line 87.2%, branch 81.4%. Up 1.4% from last week.",  url: nil,                                                    received_at: 250.minutes.ago },
  { source: demo_sources[:github],      title: "Issue commented: webhook docs need rate limits",  body: "Comment from @nora-fitz.",                           url: "https://github.com/pageburst/app/issues/139",          received_at: 270.minutes.ago },
  { source: demo_sources[:cal],         title: "Demo call booked for Friday at 11:00 AM",         body: "30-minute walkthrough with Naomi Cole.",             url: "https://app.cal.com/booking/def456",                   received_at: 280.minutes.ago },
  { source: demo_sources[:cli],         title: "Translations exported",                           body: "23 new strings ready for the translator.",           url: nil,                                                    received_at: 290.minutes.ago },
  { source: demo_sources[:status_cake], title: "pageburst.com is back online",                    body: "Recovered after 2m 41s downtime.",                   url: nil,                                                    received_at: 5.hours.ago },
  { source: demo_sources[:stripe],      title: "Emma Larsen paid $29",                            body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_el",     received_at: 320.minutes.ago },
  { source: demo_sources[:cli],         title: "Sentry triage complete",                          body: "Resolved 4, snoozed 2, opened PR for 1.",            url: nil,                                                    received_at: 340.minutes.ago },
  { source: demo_sources[:github],      title: "Issue opened: deleting a project removes assets", body: "Reported by @theo-park.",                            url: "https://github.com/pageburst/app/issues/138",          received_at: 6.hours.ago },
  { source: demo_sources[:cli],         title: "Asset audit done",                                body: "Found 14 unused images. Cleanup PR drafted.",        url: nil,                                                    received_at: 380.minutes.ago },
  { source: demo_sources[:github],      title: "Issue closed: dark mode toggle stuck on iOS",     body: "Closed by @lily-okafor.",                            url: "https://github.com/pageburst/app/issues/137",          received_at: 7.hours.ago },
  { source: demo_sources[:cli],         title: "Spike pushed: SSO with Okta",                     body: "Branch spike/sso-okta ready to walk through.",       url: nil,                                                    received_at: 450.minutes.ago },
  { source: demo_sources[:stripe],      title: "Yusuf Karaca paid $29",                           body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_yk",     received_at: 8.hours.ago },
  { source: demo_sources[:cli],         title: "Background job analysis",                         body: "Top slow: NotifyUserJob, ExportCsvJob, ReindexJob.", url: nil,                                                    received_at: 510.minutes.ago },
  { source: demo_sources[:cal],         title: "Demo call booked for Monday at 9:00 AM",          body: "30-minute walkthrough with Felix Mendez.",           url: "https://app.cal.com/booking/ghi789",                   received_at: 9.hours.ago },
  { source: demo_sources[:cli],         title: "README updated",                                  body: "Added install steps for the new Docker image.",      url: nil,                                                    received_at: 10.hours.ago },
  { source: demo_sources[:stripe],      title: "Maya Thompson paid $299",                         body: "Pageburst Team. Monthly plan.",                      url: "https://dashboard.stripe.com/payments/pi_demo_mt",     received_at: 11.hours.ago },
  { source: demo_sources[:cli],         title: "Dependency upgrade complete",                     body: "Rails 8.0.0 to 8.0.1 applied. Tests green.",         url: nil,                                                    received_at: 12.hours.ago },
  { source: demo_sources[:stripe],      title: "Olivia Park paid $29",                            body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_op",     received_at: 14.hours.ago },
  { source: demo_sources[:cli],         title: "Failing test quarantined",                        body: "Billing::InvoiceTest#proration marked flaky.",       url: nil,                                                    received_at: 15.hours.ago },
  { source: demo_sources[:cal],         title: "Demo call booked for Tuesday at 3:30 PM",         body: "30-minute walkthrough with Sophie Carter.",          url: "https://app.cal.com/booking/jkl012",                   received_at: 16.hours.ago },
  { source: demo_sources[:github],      title: "Issue opened: form validation skips required",    body: "Reported by @ravi-desai.",                           url: "https://github.com/pageburst/app/issues/136",          received_at: 18.hours.ago },
  { source: demo_sources[:cli],         title: "Commit summary ready",                            body: "12 commits from yesterday summarized for the changelog.", url: nil,                                               received_at: 19.hours.ago },
  { source: demo_sources[:stripe],      title: "Connor Walsh paid $29",                           body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_cw",     received_at: 22.hours.ago },
  { source: demo_sources[:stripe],      title: "Inês Soares paid $290",                           body: "Pageburst Pro. Annual plan.",                        url: "https://dashboard.stripe.com/payments/pi_demo_is",     received_at: 1.day.ago },
  { source: demo_sources[:cli],         title: "Weekly metrics rolled up",                        body: "MRR up 8%, 1,247 active users, 14 new signups.",     url: nil,                                                    received_at: 26.hours.ago },
  { source: demo_sources[:stripe],      title: "Aleksei Volkov paid $29",                         body: "Pageburst Pro. Monthly plan.",                       url: "https://dashboard.stripe.com/payments/pi_demo_av",     received_at: 28.hours.ago }
]

demo_notifications.each do |attrs|
  source = attrs.delete(:source)
  received = attrs.delete(:received_at)
  source.notifications.create!(received_at: received, pushed_at: received, raw_payload: "{}", **attrs)
end

demo_notification_count = demo.sources.sum { |s| s.notifications.count }
puts "Seeded demo with #{demo.sources.count} sources and #{demo_notification_count} notifications"
