# frozen_string_literal: true

# Ensure GlobalID is loaded
require 'global_id'

# Clear existing data
Project.destroy_all
Comment.destroy_all
User.destroy_all

puts "Creating sample users..."

# Create users
users = [
  { full_name: "Jan Novák", email: "jan.novak@example.com", role: "admin", user_type: "internal", phone: "+420 123 456 789", personal_number: "12345" },
  { full_name: "Marie Svobodová", email: "marie.svobodova@example.com", role: "user", user_type: "internal", phone: "+420 987 654 321" },
  { full_name: "Petr Dvořák", email: "petr.dvorak@example.com", role: "admin", user_type: "external" },
  { full_name: "Jana Nováková", email: "jana.novakova@example.com", role: "user", user_type: "internal" },
  { full_name: "Tomáš Černý", email: "tomas.cerny@example.com", role: "user", user_type: "external" },
  { full_name: "Petra Procházková", email: "petra.prochazkova@example.com", role: "admin", user_type: "internal" },
  { full_name: "Martin Veselý", email: "martin.vesely@example.com", role: "user", user_type: "internal" },
  { full_name: "Eva Marková", email: "eva.markova@example.com", role: "user", user_type: "external" }
]

created_users = users.map do |user_attrs|
  User.create!(user_attrs.merge(
    last_sign_in_at: rand(1..30).days.ago,
    sign_in_count: rand(1..50)
  ))
end

puts "Created #{created_users.count} users"

# Create comments
puts "Creating sample comments..."

comments_data = [
  "Výborná práce!",
  "Potřebujeme to upravit.",
  "Souhlasím s návrhem.",
  "Mám dotaz ohledně implementace.",
  "Skvělý nápad!"
]

created_users.each do |user|
  rand(1..3).times do
    Comment.create!(
      user: user,
      content: comments_data.sample
    )
  end
end

puts "Created #{Comment.count} comments"
puts "Seed data created successfully!"

puts "Creating demo projects (double-click to edit: /admin/projects)..."
owner = User.find_by(email: "jan.novak@example.com")
long_description = "<div>Rekonstrukce dětského hřiště v parku. <strong>Tři etapy</strong>: demontáž starých prvků, " \
                   "nové dopadové plochy a montáž. Podrobnosti v <a href=\"https://example.com/projekt\">projektové dokumentaci</a>. " \
                   "Termíny se mohou posunout podle počasí a dodávek materiálu od výrobce.</div>"
Project.create!(name: "Hřiště Stromovka", code: "PRJ-001", website: "https://example.com/stromovka",
                budget: 1_250_000.50, team_size: 6, starts_on: Date.new(2027, 3, 1), deadline_at: Time.zone.local(2027, 6, 30, 16, 0),
                summary: "Kompletní rekonstrukce.\nTři etapy, viz popis.", description: long_description,
                active: true, priority: "high", status: "running", owner:)
Project.create!(name: "Hřiště Letná (archiv)", code: "PRJ-000", budget: 400_000, team_size: 3, starts_on: Date.new(2025, 4, 1),
                summary: "Hotovo, archivováno.", active: false, archived: true, priority: "low", status: "done", owner:)
puts "Created #{Project.count} projects"
