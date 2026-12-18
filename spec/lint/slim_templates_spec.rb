# frozen_string_literal: true

require 'rails_helper'

# The gemspec accepts any slim-rails, so hosts run the gem's templates on Slim 4 as well (siposervis
# locks slim 4.1.0). Slim 5 reads `|<` / `|>` as "text with a leading / trailing space"; Slim 4 has
# no such modifier and prints the bracket, which put "59< záznamů" on every list page.
RSpec.describe 'Gem Slim templates' do
  templates = Dir[File.expand_path('../../lib/**/*.slim', __dir__)]

  it 'finds the templates it checks' do
    expect(templates).not_to be_empty
  end

  it 'use no Slim-5-only text modifiers, so Slim 4 hosts do not print a stray < or >' do
    offenders = templates.flat_map do |path|
      File.readlines(path).each_with_index.filter_map do |line, i|
        "#{path.sub(%r{.*/lib/}, 'lib/')}:#{i + 1}: #{line.strip}" if line.match?(/^\s*[|'][<>]/)
      end
    end

    expect(offenders).to be_empty, "Slim-5-only `|<`/`|>` (use `= \"…\"` or a trailing `'`):\n#{offenders.join("\n")}"
  end
end
