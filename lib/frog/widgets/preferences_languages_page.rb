# frozen_string_literal: true

# preferences_languages_page.rb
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
require_relative '../services/telemetry'
require_relative '../types/language_item'
require_relative 'language_row'

module Frog
  module Widgets
    class PreferencesLanguagesPage < Adw::PreferencesPage
      type_register

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/preferences_languages.ui")
          bind_template_child('banner')
          bind_template_child('views')
          bind_template_child('search_bar')
          bind_template_child('language_search_entry')
          bind_template_child('list_view')
          bind_template_child('model')
          bind_template_child('list_store')
          bind_template_child('revealer')

          bind_template_callback('_on_banner_clicked') { |page, _| page.on_banner_clicked }
          bind_template_callback('_on_item_setup') { |page, factory, item| page.on_item_setup(factory, item) }
          bind_template_callback('_on_item_bind') { |page, factory, item| page.on_item_bind(factory, item) }
          bind_template_callback('_on_add_language') { |page, sender| page.on_add_language(sender) }
        end
      end

      def initialize
        super()

        @settings = Gtk::Application.default.settings

        # Populate language list
        Frog.language_manager.available_codes.each do |lang_code|
          list_store_widget.append(Types::LanguageItem.new(
            code: lang_code,
            title: Frog.language_manager.get_language(lang_code)
          ))
        end

        # Connect signals
        Frog.language_manager.signal_connect('added') { on_language_added }
        Frog.language_manager.signal_connect('downloaded') { on_language_added }
        Frog.language_manager.signal_connect('removed') { on_language_removed }

        language_search_entry_widget.signal_connect('search-changed') { on_language_search }
        language_search_entry_widget.signal_connect('stop-search') { on_language_search_stop }
        search_bar_widget.signal_connect('notify::search-mode-enabled') { on_search_mode_enabled }

        load_languages
        activate_filter

        check_connection
      end

      def do_show
        Services.telemetry.capture_page_view('preferences_languages')
      end

      def check_connection
        # Check for access to GitHub
        network_monitor = Gio::NetworkMonitor.default
        address = Gio::NetworkAddress.new('raw.githubusercontent.com', 443)

        unless network_monitor.can_reach(address)
          banner_widget.title = "Models location unreachable. Check your internet connection."
          banner_widget.revealed = true
          return
        end

        # Check for metered connection
        if network_monitor.network_metered?
          banner_widget.title = "You are on a metered connection. Be careful to download languages."
          banner_widget.revealed = true
          return
        end

        banner_widget.revealed = false
      end

      def on_banner_clicked
        check_connection
      end

      def on_item_setup(factory, item)
        row = LanguageRow.new
        item.child = row
      end

      def on_item_bind(factory, list_item)
        row = list_item.child
        item = list_item.item
        row.item = item
      end

      def on_add_language(sender)
        if search_mode?
          activate_filter
          search_bar_widget.search_mode_enabled = false
        else
          deactivate_filter
          search_bar_widget.search_mode_enabled = true
          language_search_entry_widget.grab_focus
        end
      end

      def load_languages
        list_store_widget.remove_all
        Frog.language_manager.available_codes.each do |lang_code|
          list_store_widget.append(Frog.language_manager.get_language_item(lang_code))
        end
      end

      def search_mode?
        search_bar_widget.search_mode_enabled?
      end

      def activate_filter(search_text = nil)
        filter = Gtk::CustomFilter.new do |item|
          self.class.filter_func(item, search_text)
        end
        model_widget.filter = filter
        toggle_empty_state(model_widget.n_items.zero?)
      end

      def deactivate_filter
        model_widget.filter = nil
      end

      def on_language_search
        activate_filter(language_search_entry_widget.text)
      end

      def on_language_search_stop
        language_search_entry_widget.text = ''
        search_bar_widget.search_mode_enabled = false
        revealer_widget.reveal_child = true
        activate_filter
      end

      def on_search_mode_enabled
        activate_filter unless search_bar_widget.search_mode_enabled?
      end

      def self.filter_func(item, user_data)
        if user_data && !user_data.empty?
          item.title.downcase.include?(user_data.downcase)
        else
          Frog.language_manager.downloaded_codes.include?(item.code)
        end
      end

      def on_language_added
        activate_filter unless search_bar_widget.search_mode_enabled?
      end

      def on_language_removed
        activate_filter unless search_bar_widget.search_mode_enabled?
      end

      def toggle_empty_state(is_empty)
        if is_empty
          views_widget.visible_child_name = 'empty_state'
        else
          views_widget.visible_child_name = 'languages_state'
        end
      end

      private

      def banner_widget
        @banner_widget ||= get_template_child(PreferencesLanguagesPage, 'banner')
      end

      def views_widget
        @views_widget ||= get_template_child(PreferencesLanguagesPage, 'views')
      end

      def search_bar_widget
        @search_bar_widget ||= get_template_child(PreferencesLanguagesPage, 'search_bar')
      end

      def language_search_entry_widget
        @language_search_entry_widget ||= get_template_child(PreferencesLanguagesPage, 'language_search_entry')
      end

      def list_view_widget
        @list_view_widget ||= get_template_child(PreferencesLanguagesPage, 'list_view')
      end

      def model_widget
        @model_widget ||= get_template_child(PreferencesLanguagesPage, 'model')
      end

      def list_store_widget
        @list_store_widget ||= get_template_child(PreferencesLanguagesPage, 'list_store')
      end

      def revealer_widget
        @revealer_widget ||= get_template_child(PreferencesLanguagesPage, 'revealer')
      end
    end
  end
end
