# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'FormMixin copy button on a form row (copy:)', type: :component do
  let(:component_class) do
    Class.new(FlexiAdmin::Components::Resource::FormComponent) do
      attr_accessor :body

      def self.name

        'RowCopyComponent'

      end

      def call
        instance_exec(&body)
      end
    end
  end

  def render_body(disabled: false, &body)
    component = component_class.new(create(:user, full_name: 'Jana Nová'), disabled:)
    component.body = body
    render_inline(component)
  end

  context 'a row whose content is a link (BoM detail "Katalogové číslo" links to the catalogue product)' do
    it 'copies the number given in copy:, not the link markup, so the user pastes a clean value' do
      render_body do
        render_form_row(:catalog_number, helpers.link_to('HHFI2C01-0002-00', '/catalog/1'),
                        label: 'Katalogové číslo', copy: 'HHFI2C01-0002-00')
      end

      wrapper = page.find(".form-row .copy-field-wrapper--inline[data-controller='copy-to-clipboard']")
      expect(wrapper['data-copy-to-clipboard-text-value']).to eq('HHFI2C01-0002-00')
      expect(wrapper).to have_link('HHFI2C01-0002-00', href: '/catalog/1')
      expect(wrapper).to have_css("button.copy-field-btn[type='button'][data-action='click->copy-to-clipboard#copy'] i.bi-clipboard")
    end

    it 'shows the button in an editable form too, because the row content is not an input the lock would expose' do
      render_body(disabled: false) { render_form_row(:n, 'x', label: 'N', copy: 'x') }

      expect(page).to have_css('.copy-field-wrapper--inline .copy-field-btn')
    end

    it 'keeps the button keyboard-silent and labelled, like the field copy button but named for screen readers' do
      render_body { render_form_row(:n, 'x', label: 'N', copy: 'x') }

      btn = page.find('.copy-field-btn')
      expect(btn['tabindex']).to eq('-1')
      expect(btn['aria-label']).to be_present
    end
  end

  context 'a row without copy: (every existing call site)' do
    it 'renders exactly as before — no wrapper, no button' do
      render_body { render_form_row(:version, 'v1', label: 'Verze') }

      expect(page).to have_css('.form-row', text: 'v1')
      expect(page).to have_no_css('.copy-field-wrapper')
    end

    it 'treats a blank value as "nothing to copy", so a product without a number gets no dead button' do
      render_body { render_form_row(:catalog_number, 'x', label: 'N', copy: '') }

      expect(page).to have_no_css('.copy-field-wrapper')
    end

    it 'does not leak copy: onto the row div as an HTML attribute' do
      render_body { render_form_row(:n, 'x', label: 'N', copy: 'v') }

      expect(page).to have_no_css('.form-row[copy]')
    end
  end

  context 'field blocks and custom components carry the same option' do
    it 'field(..., copy:) wraps the block content' do
      render_body do
        field(:badges, label: 'Štítky', copy: 'A-1') { helpers.content_tag(:span, 'A-1', class: 'badge') }
      end

      expect(page).to have_css(".copy-field-wrapper--inline[data-copy-to-clipboard-text-value='A-1'] span.badge")
    end

    it 'custom_field(..., copy:) wraps the rendered component' do
      badge = Class.new(ViewComponent::Base) do
        def self.name
          'BadgeComponent'
        end
        def call
          content_tag(:span, 'B-2', class: 'badge')
        end
      end
      render_body { custom_field(badge.new, label: 'Kód', copy: 'B-2') }

      expect(page).to have_css(".copy-field-wrapper--inline[data-copy-to-clipboard-text-value='B-2'] span.badge")
    end
  end

  context 'the existing copy button on a locked form (unchanged)' do
    it 'still wraps a disabled text field with the input-reading variant (no explicit value)' do
      render_body(disabled: true) { text_field(:full_name, label: 'Jméno') }

      wrapper = page.find(".copy-field-wrapper[data-controller='copy-to-clipboard']")
      expect(wrapper[:class]).not_to include('copy-field-wrapper--inline')
      expect(wrapper['data-copy-to-clipboard-text-value']).to be_nil
      expect(wrapper).to have_css('input[disabled]')
    end
  end
end
