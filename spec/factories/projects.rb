# frozen_string_literal: true

FactoryBot.define do
  factory :project do
    sequence(:name) { |n| "Hřiště #{n}" }
    code { 'PRJ-001' }
    website { 'https://example.com/hriste' }
    budget { 1_250_000.5 }
    team_size { 6 }
    starts_on { Date.new(2027, 3, 1) }
    summary { "Kompletní rekonstrukce.\nTři etapy." }
    description { '<div>Rekonstrukce dětského hřiště v parku.</div>' }
    active { true }
    priority { 'high' }
    status { 'running' }
    association :owner, factory: :user

    # Edit and delete are greyed out on the show page (disable_buttons).
    trait :archived do
      archived { true }
    end
  end
end
