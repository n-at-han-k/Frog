# frozen_string_literal: true

# language_row.rb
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

module Frog
  module Widgets
    class LanguageRow < Gtk::Overlay
      type_register

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/language_row.ui")
          bind_template_child('label')
          bind_template_child('install_btn')
          bind_template_child('remove_btn')
          bind_template_child('progress_bar')
          bind_template_child('revealer')

          bind_template_callback('_on_download') { |row, btn| row.on_download(btn) }
          bind_template_callback('_on_remove') { |row, btn| row.on_remove(btn) }
        end
      end

      attr_reader :item

      def initialize(**kwargs)
        super(**kwargs)

        Frog.language_manager.signal_connect('downloading') { |_, code, progress| update_progress(code, progress) }
        Frog.language_manager.signal_connect('downloaded') { |_, code| on_downloaded(code) }

        progress_bar_widget.fraction = 0.14

        GLib::Idle.add do
          update_ui
          GLib::Source::REMOVE
        end
      end

      def item=(item)
        @item = item
        label_widget.label = @item.title
      end

      def update_ui
        return unless @item

        # English is a default language, therefore, should be no way to remove it
        if @item.code == 'eng'
          install_btn_widget.visible = false
          remove_btn_widget.sensitive = false
          return
        end

        # Installed
        if Frog.language_manager.downloaded_codes.include?(@item.code)
          remove_btn_widget.visible = true
          install_btn_widget.visible = false
        # In progress
        elsif Frog.language_manager.loading_languages.key?(@item.code)
          install_btn_widget.sensitive = false
        # Not Installed
        else
          install_btn_widget.visible = true
          remove_btn_widget.visible = false
          revealer_widget.reveal_child = false
        end
      end

      def update_progress(code, progress)
        return unless @item && @item.code == code

        GLib::Idle.add do
          late_update(code, progress)
          GLib::Source::REMOVE
        end
      end

      def late_update(code, progress)
        return unless @item && @item.code == code

        revealer_widget.reveal_child = true unless revealer_widget.reveal_child?

        progress_bar_widget.fraction = progress / 100.0
        progress_bar_widget.pulse_step = 0.05

        revealer_widget.reveal_child = false if progress >= 100
      end

      def on_download(btn)
        return if Frog.language_manager.loading_languages.key?(@item.code)

        Frog.language_manager.download(@item.code)
        update_ui
      end

      def on_remove(btn)
        return if Frog.language_manager.loading_languages.key?(@item.code)

        if Frog.language_manager.downloaded_codes.include?(@item.code)
          Frog.language_manager.remove_language(@item.code)
          update_ui
        end
      end

      def on_downloaded(code)
        return unless @item && @item.code == code

        GLib::Idle.add do
          update_ui
          GLib::Source::REMOVE
        end
      end

      private

      def label_widget
        @label_widget ||= get_template_child(LanguageRow, 'label')
      end

      def install_btn_widget
        @install_btn_widget ||= get_template_child(LanguageRow, 'install_btn')
      end

      def remove_btn_widget
        @remove_btn_widget ||= get_template_child(LanguageRow, 'remove_btn')
      end

      def progress_bar_widget
        @progress_bar_widget ||= get_template_child(LanguageRow, 'progress_bar')
      end

      def revealer_widget
        @revealer_widget ||= get_template_child(LanguageRow, 'revealer')
      end
    end
  end
end
