# frozen_string_literal: true

# welcome_page.rb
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
require_relative 'language_popover'

module Frog
  module Widgets
    class WelcomePage < Adw::NavigationPage
      type_register

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/welcome_page.ui")
          bind_template_child('spinner')
          bind_template_child('welcome')
          bind_template_child('lang_combo')
          bind_template_child('language_popover')
        end
      end

      def initialize
        super()

        logo = Gdk::Texture.new_from_resource("#{Config::RESOURCE_PREFIX}/icons/#{Config::APP_ID}.svg")
        welcome_widget.paintable = logo

        language_popover_widget.signal_connect('language-changed') do |_, language|
          on_language_changed(language)
        end

        @settings = Gtk::Application.default.settings

        lang_combo_widget.label = Frog.language_manager.get_language(
          @settings.get_string('active-language')
        )
      end

      def do_showing
        Services.telemetry.capture_page_view('welcome')
      end

      def on_language_changed(language)
        lang_combo_widget.label = language.title
        @settings.set_string('active-language', language.code)
        @settings.sync
      end

      # Public accessors for template children
      def spinner
        spinner_widget
      end

      private

      def spinner_widget
        @spinner_widget ||= get_template_child(WelcomePage, 'spinner')
      end

      def welcome_widget
        @welcome_widget ||= get_template_child(WelcomePage, 'welcome')
      end

      def lang_combo_widget
        @lang_combo_widget ||= get_template_child(WelcomePage, 'lang_combo')
      end

      def language_popover_widget
        @language_popover_widget ||= get_template_child(WelcomePage, 'language_popover')
      end
    end
  end
end
