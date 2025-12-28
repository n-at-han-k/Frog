# frozen_string_literal: true

# language_popover.rb
#
# Copyright 2021-2025 Andrey Maksimov
#
# Permission is hereby granted, free of charge, to any person obtaining
# a copy of this software and associated documentation files (the
# "Software"), to deal in the Software without restriction, including
# without limitation the rights to use, copy, modify, merge, publish,
# distribute, sublicense, and/or sell copies of the Software, and to
# permit persons to whom the Software is furnished to do so, subject to
# the following conditions:
#
# The above copyright notice and this permission notice shall be
# included in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
# EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
# MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
# NONINFRINGEMENT. IN NO EVENT SHALL THE X CONSORTIUM BE LIABLE FOR ANY
# CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
# TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
# SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

require_relative '../config'
require_relative '../types/language_item'
require_relative '../services/telemetry'
require_relative 'language_popover_row'

module Frog
  module Widgets
    class LanguagePopover < Gtk::Popover
      type_register

      define_signal('language-changed', GLib::Type['void'], Types::LanguageItem)

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/language_popover.ui")
          bind_template_child('views')
          bind_template_child('search_box')
          bind_template_child('entry')
          bind_template_child('list_view')

          bind_template_callback('_on_search_activate') { |popover, entry| popover.on_search_activate(entry) }
          bind_template_callback('_on_language_activate') { |popover, listbox, row| popover.on_language_activate(listbox, row) }
          bind_template_callback('_on_search_changed') { |popover, entry| popover.on_search_changed(entry) }
          bind_template_callback('_on_stop_search') { |popover, entry| popover.on_stop_search(entry) }
          bind_template_callback('_on_popover_show') { |popover, _| popover.on_popover_show }
          bind_template_callback('_on_popover_closed') { |popover| popover.on_popover_closed }
          bind_template_callback('_on_add_clicked') { |popover, _| popover.on_add_clicked }
        end
      end

      attr_accessor :active_language

      def initialize
        super()

        @settings = Gtk::Application.default.settings
        @lang_list = Gio::ListStore.new(Types::LanguageItem)

        # Set default language
        Frog.language_manager.signal_connect('downloaded') { on_language_downloaded }
        Frog.language_manager.signal_connect('removed') { on_language_removed }

        @active_language = @settings.get_string('active-language')

        bind_model

        signal_connect('show') { Services.telemetry.capture_page_view('language_popover') }
      end

      def bind_model
        @filter = Gtk::CustomFilter.new { |item| on_language_filter(item, nil) }
        @filter_list = Gtk::FilterListModel.new(@lang_list, @filter)
        list_view_widget.bind_model(@filter_list) { |item| LanguagePopoverRow.new(item) }
      end

      def on_language_filter(proposal, text)
        return true unless text
        proposal.title.downcase.include?(text.downcase)
      end

      def on_language_downloaded
        populate_model
      end

      def on_language_removed
        populate_model
      end

      def on_search_activate(entry)
        Services.telemetry.capture('language_search activated')
        on_language_activate(list_view_widget, 0)
      end

      def on_language_activate(listbox, row)
        item = row.lang
        signal_emit('language-changed', item)
        @active_language = item.code
        Frog.language_manager.active_language = item
        Services.telemetry.capture('language-activated', { 'language' => @active_language })
        popdown
      end

      def on_search_changed(entry)
        query = entry.text.strip
        new_filter = Gtk::CustomFilter.new { |item| on_language_filter(item, query) }
        @filter_list.filter = new_filter
        toggle_empty_state(@filter_list.n_items.zero?)
      end

      def on_stop_search(entry)
        popdown
      end

      def on_popover_show
        populate_model
      end

      def on_popover_closed
        entry_widget.text = ''
      end

      def on_add_clicked
        activate_action('app.preferences')
        popdown
      end

      def populate_model
        @lang_list.remove_all

        downloaded_languages = Frog.language_manager.downloaded_languages(force: true)
        downloaded_languages.each do |lang|
          code = Frog.language_manager.get_language_code(lang)
          @lang_list.append(Types::LanguageItem.new(
            code: code,
            title: lang,
            selected: @active_language == code
          ))
        end

        if Frog.language_manager.downloaded_codes.include?(@active_language)
          signal_emit('language-changed', Frog.language_manager.get_language_item(@active_language))
        else
          signal_emit('language-changed', Frog.language_manager.get_language_item('eng'))
        end
      end

      def toggle_empty_state(is_empty)
        if is_empty
          views_widget.visible_child_name = 'empty_page'
        else
          views_widget.visible_child_name = 'languages_page'
        end
      end

      private

      def views_widget
        @views_widget ||= get_template_child(LanguagePopover, 'views')
      end

      def search_box_widget
        @search_box_widget ||= get_template_child(LanguagePopover, 'search_box')
      end

      def entry_widget
        @entry_widget ||= get_template_child(LanguagePopover, 'entry')
      end

      def list_view_widget
        @list_view_widget ||= get_template_child(LanguagePopover, 'list_view')
      end
    end
  end
end
