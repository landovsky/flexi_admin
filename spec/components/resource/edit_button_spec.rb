# frozen_string_literal: true

require 'rails_helper'

# Tomas: "Edit button in top right corner is too far" — on a long or wide form the pencil sits at the
# other end of the screen from the fields. A locked form now carries its own Edit button at the
# bottom, where Uložit / Zrušit appear once it is unlocked. Then: "is it possible to have the buttons
# at both positions?" — so both is the default and :bottom / :top are the one-place layouts.
RSpec.describe 'Edit button at the bottom of a locked form', type: :component do
  let(:user) { create(:user, full_name: 'Jana Nová') }
  let(:bottom_edit) { '.fa-edit-button-row button[data-testid="fa-edit-button"]' }
  let(:top_edit) { '.actions .btn[data-controller="form"]' }

  # A form like hriste's: it calls submit whether or not it is locked.
  let(:form_class) do
    Class.new(FlexiAdmin::Components::Resource::FormComponent) do
      attr_accessor :body

      def self.name = 'EditButtonFormComponent'

      def call
        form(url: resource.persisted? ? resource_path(resource) : resources_path, method: :patch) do
          safe_join([text_field('user[full_name]', label: 'Jméno', value: -> { resource.full_name }),
                     *Array(body).map { |step| instance_exec(&step) }])
        end
      end
    end
  end

  def form_component(resource = user, disabled: true, body: [-> { submit }])
    form_class.new(resource, disabled:).tap { |c| c.body = body }
  end

  def render_form(...)
    with_request_url("/admin/users/#{user.id}") { render_inline(form_component(...)) }
  end

  around do |example|
    previous = FlexiAdmin::Config.configuration.edit_button_position
    example.run
  ensure
    FlexiAdmin::Config.configuration.edit_button_position = previous
  end

  describe 'FormMixin#submit' do
    context 'a locked form of a saved record (show page before clicking Edit)' do
      it 'offers Upravit where Uložit / Zrušit will appear, fetching the edit form like the pencil did' do
        render_form

        expect(page).to have_css("#{bottom_edit}[type=button][data-action='click->form#enable']" \
                                 "[data-form-resource-path-value='/admin/users/#{user.id}/edit']", text: 'Upravit')
      end

      it 'drops the greyed-out Uložit / Zrušit, which only said "you cannot do this yet"' do
        render_form

        expect(page).to have_no_button('Uložit')
        expect(page).to have_no_text('Zrušit')
      end
    end

    context 'an unlocked form (after clicking Edit)' do
      it 'is unchanged: Uložit and Zrušit, no Upravit' do
        render_form(disabled: false)

        expect(page).to have_button('Uložit')
        expect(page).to have_button('Zrušit')
        expect(page).to have_no_css(bottom_edit)
      end
    end

    context 'a record that is not saved yet has no edit path' do
      it 'keeps the greyed-out pair rather than crashing on edit_resource_path' do
        render_form(User.new)

        expect(page).to have_button('Uložit', disabled: true)
        expect(page).to have_no_css(bottom_edit)
      end
    end

    context 'a host that wants the old row on one form' do
      it 'keeps it with edit_button: false' do
        render_form(body: [-> { submit(edit_button: false) }])

        expect(page).to have_button('Uložit', disabled: true)
        expect(page).to have_no_css(bottom_edit)
      end
    end

    context 'a host that wants the old layout everywhere (config.edit_button_position = :top)' do
      it 'keeps the greyed-out pair' do
        FlexiAdmin::Config.configuration.edit_button_position = :top
        render_form

        expect(page).to have_button('Uložit', disabled: true)
        expect(page).to have_no_css(bottom_edit)
      end

      it 'fails loudly on a typo instead of silently moving the button' do
        FlexiAdmin::Config.configuration.edit_button_position = :botom

        expect { FlexiAdmin::Config.configuration.edit_button_position }.to raise_error(ArgumentError, /botom/)
      end

      it 'defaults to :both' do
        expect(FlexiAdmin::Config::Store.new.edit_button_position).to eq(:both)
      end
    end

    context 'a user without the right to update (CanCan)' do
      let(:ability) { Struct.new(:allowed) { def can?(*) = allowed }.new(false) }

      it 'gets no Upravit: the unlocked form would come back locked anyway' do
        stub_const('CanCan', Module.new)
        denied = ability
        component = Class.new(form_class) do
          define_method(:helpers) { super().tap { |h| h.define_singleton_method(:current_ability) { denied } } }
        end.new(user, disabled: true)
        component.body = [-> { submit }]

        with_request_url("/admin/users/#{user.id}") { render_inline(component) }

        expect(page).to have_no_css(bottom_edit)
        expect(page).to have_button('Uložit', disabled: true)
      end
    end
    context 'a form rendered outside the page slot, for a record that must stay locked (hriste: discarded order)' do
      it 'stays off when the form component overrides edit_button_permitted?' do
        component = Class.new(form_class) do
          private

          def edit_button_permitted? = false
        end.new(user, disabled: true)
        component.body = [-> { submit }]

        with_request_url("/admin/users/#{user.id}") { render_inline(component) }

        expect(page).to have_no_css(bottom_edit)
      end
    end
  end

  describe 'FormMixin#edit_button' do
    context 'a form that skips submit while locked (siposervis: = submit unless disabled)' do
      it 'gets the bottom Edit button by adding = edit_button' do
        render_form(body: [-> { submit unless disabled }, -> { edit_button }])

        expect(page).to have_css(bottom_edit, count: 1, text: 'Upravit')
      end

      it 'draws nothing once the form is unlocked, so the line can stay in the template' do
        render_form(disabled: false, body: [-> { submit unless disabled }, -> { edit_button }])

        expect(page).to have_no_css(bottom_edit)
        expect(page).to have_button('Uložit')
      end
    end

    it 'draws one button when a form calls both submit and edit_button' do
      render_form(body: [-> { submit }, -> { edit_button }])

      expect(page).to have_css(bottom_edit, count: 1)
    end
  end

  describe 'on a show page (Resource::ViewComponent)' do
    def render_page(form: form_component, **options)
      context = FlexiAdmin::Models::Resources::Context.build(resource: user, scope: 'users')
      with_request_url("/admin/users/#{user.id}") do
        render_inline(FlexiAdmin::Components::Resource::ViewComponent.new(context, **options)) do |page_component|
          page_component.with_form { form.render_in(vc_test_controller.view_context) }
        end
      end
    end

    context 'the default (config.edit_button_position = :both): Tomas wants it in both places' do
      it 'keeps the top-right pencil and adds the bottom one, so nothing a host had disappears' do
        render_page

        expect(page).to have_css(bottom_edit)
        expect(page).to have_css(top_edit)
      end
    end

    context 'config.edit_button_position = :bottom (short forms: both would be on screen at once)' do
      before { FlexiAdmin::Config.configuration.edit_button_position = :bottom }

      it 'leaves out the top-right pencil, so there is one Edit button and it is next to the fields' do
        render_page

        expect(page).to have_css(bottom_edit)
        expect(page).to have_no_css(top_edit)
      end

      it 'keeps the delete button where it was' do
        render_page

        expect(page).to have_css('.actions .btn[data-controller="delete"]')
      end

      it 'keeps the pencil when the form never calls submit, so the page does not lose its only Edit button' do
        render_page(form: form_component(body: []))

        expect(page).to have_css(top_edit)
        expect(page).to have_no_css(bottom_edit)
      end
    end

    context 'a page that hides Edit (hide_buttons: :edit)' do
      it 'hides the bottom one too and keeps the old greyed-out pair' do
        render_page(hide_buttons: :edit)

        expect(page).to have_no_css(bottom_edit)
        expect(page).to have_no_css(top_edit)
        expect(page).to have_button('Uložit', disabled: true)
      end
    end

    context 'a page that greys out its buttons (hriste: a discarded order)' do
      it 'greys out the bottom one with the same tooltip and no way to unlock the form' do
        render_page(disable_buttons: true, disabled_message: 'Zakázka je smazaná')

        expect(page).to have_css("#{bottom_edit}.disabled[disabled][data-tooltip='Zakázka je smazaná']", text: 'Upravit')
        expect(page).to have_no_css("#{bottom_edit}[data-action]")
      end
    end

    context 'config.edit_button_position = :top (pre-0.0.8 layout)' do
      it 'shows only the top-right pencil' do
        FlexiAdmin::Config.configuration.edit_button_position = :top
        render_page

        expect(page).to have_no_css(bottom_edit)
        expect(page).to have_css(top_edit)
      end
    end

    it 'does not leak the page rules into a form rendered after the page (the Zrušit turbo stream)' do
      render_page(disable_buttons: true)
      render_form

      expect(page).to have_css("#{bottom_edit}[data-action='click->form#enable']")
    end
  end
end
