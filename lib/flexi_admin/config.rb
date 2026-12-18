# frozen_string_literal: true

module FlexiAdmin
  class Config
    PAGINATE_PER_OPTIONS = [12, 24, 48, 96].freeze
    PAGINATE_PER_DEFAULT = 12
    # How many rows an autocomplete offers when the field is focused but empty.
    AUTOCOMPLETE_SUGGESTIONS_DEFAULT = 12
    # Submit buttons lock, spin while saving and then show ✓ / ✕ (submit_button_controller.js).
    # Set to false to get the plain pre-0.0.8 <input type="submit"> everywhere.
    SUBMIT_BUTTON_STATES_DEFAULT = true
    # Live search: the list filters this many ms after the last keystroke in the filter bar's search
    # field (filter_auto_submit_controller.js). Off by default (0 / nil: only on blur or Enter);
    # opt in with e.g. FlexiAdmin::Config.configure { |c| c.live_search_delay = 350 }.
    LIVE_SEARCH_DELAY_DEFAULT = 0
    # List state in the URL: sorting, paging and the page size of an index list are fetched as a
    # turbo stream, so the address bar keeps the unsorted first page and a reload, Back or a shared
    # link loses them. Opt in and the browser URL follows (fa_sort / fa_order / fa_page /
    # fa_per_page):
    #   :advance - each sort / page click is a history entry; Back steps back through them
    #   :replace - the current entry is rewritten; Back leaves the list
    #   false    - the default: the URL does not change, as before
    # FlexiAdmin::Config.configure { |c| c.list_url_state = :advance }  (true means :advance)
    LIST_URL_STATE_DEFAULT = false
    LIST_URL_STATE_MODES = %i[advance replace].freeze
    # Where a show page's Edit button sits while its form is locked:
    #   :both   - the default: the top-right pencil of Resource::ViewComponent as before, plus an Edit
    #             button at the bottom of the form, where Uložit / Zrušit appear once it is unlocked
    #             (FormMixin#submit draws it instead of the greyed-out Uložit / Zrušit). Nothing a
    #             host had disappears.
    #   :bottom - only the bottom one: the pencil is left out, but only when the form drew its own
    #             (a form that never calls #submit keeps the pencil). For short forms, where both
    #             would be on screen at once.
    #   :top    - only the top-right pencil, the locked form shows greyed-out Uložit / Zrušit (pre-0.0.8)
    # FlexiAdmin::Config.configure { |c| c.edit_button_position = :bottom }
    EDIT_BUTTON_POSITION_DEFAULT = :both
    EDIT_BUTTON_POSITIONS = %i[bottom both top].freeze

    # Double-click to edit: a double-click on a field of a locked form does what the page's Edit
    # button does (the whole form opens for editing; the double-clicked field gets the cursor).
    # Only when that button is on the page and enabled, so permissions, disable_buttons and
    # hide_buttons: :edit still decide. Mouse and pen only. Off by default, because it takes over the
    # double-click that selects a word. Opt in:
    #   FlexiAdmin::Config.configure { |c| c.dblclick_to_edit = true }
    # Per form: FormComponent.new(resource, dblclick_edit: false). Per area: data-fa-dblclick-ignore.
    DBLCLICK_TO_EDIT_DEFAULT = false

    def self.paginate_per_options
      PAGINATE_PER_OPTIONS
    end

    def self.paginate_per_default
      PAGINATE_PER_DEFAULT
    end

    class Store
      attr_accessor :namespace, :module_namespace, :paginate_per, :paginate_per_options,
                    :autocomplete_suggestions, :submit_button_states, :live_search_delay,
                    :dblclick_to_edit
      attr_writer :list_url_state, :edit_button_position

      def initialize
        @paginate_per = PAGINATE_PER_DEFAULT
        @paginate_per_options = PAGINATE_PER_OPTIONS
        @autocomplete_suggestions = AUTOCOMPLETE_SUGGESTIONS_DEFAULT
        @submit_button_states = SUBMIT_BUTTON_STATES_DEFAULT
        @live_search_delay = LIVE_SEARCH_DELAY_DEFAULT
        @list_url_state = LIST_URL_STATE_DEFAULT
        @edit_button_position = EDIT_BUTTON_POSITION_DEFAULT
        @dblclick_to_edit = DBLCLICK_TO_EDIT_DEFAULT
      end

      # :bottom, :both or :top (false = :top); a typo fails loudly instead of silently moving the button.
      def edit_button_position
        return :top if @edit_button_position == false

        position = @edit_button_position.presence&.to_sym || EDIT_BUTTON_POSITION_DEFAULT
        return position if EDIT_BUTTON_POSITIONS.include?(position)

        raise ArgumentError, "FlexiAdmin edit_button_position: #{@edit_button_position.inspect} " \
                             "(expected :bottom, :both or :top)"
      end

      def edit_button_at_bottom?
        edit_button_position != :top
      end

      # :advance, :replace or nil (off). Anything else is a host typo: fail loudly at boot, not by
      # silently leaving the URL alone.
      def list_url_state
        mode = @list_url_state == true ? :advance : @list_url_state
        return nil if mode.blank? || mode == false

        mode = mode.to_sym
        return mode if LIST_URL_STATE_MODES.include?(mode)

        raise ArgumentError, "FlexiAdmin list_url_state: #{@list_url_state.inspect} " \
                             "(expected :advance, :replace or false)"
      end
    end

    class << self
      attr_writer :configuration

      def configuration
        @configuration ||= FlexiAdmin::Config::Store.new
      end

      def configure
        yield(configuration)
        WillPaginate.per_page = configuration.paginate_per
      end
    end
  end
end
