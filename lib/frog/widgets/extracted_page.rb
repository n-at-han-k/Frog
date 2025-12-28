# frozen_string_literal: true

# extracted_page.rb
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
require_relative '../gobject_worker'
require_relative '../services/share_service'
require_relative '../services/telemetry'
require_relative '../services/tts'
require_relative 'share_row'

module Frog
  module Widgets
    class ExtractedPage < Adw::NavigationPage
      type_register

      define_signal('go-back', GLib::Type['void'], Integer)
      define_signal('on-listen-start', GLib::Type['void'])
      define_signal('on-listen-stop', GLib::Type['void'])

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/extracted_page.ui")
          bind_template_child('share_list_box')
          bind_template_child('grab_btn')
          bind_template_child('text_copy_btn')
          bind_template_child('text_view')
          bind_template_child('buffer')
        end
      end

      def initialize
        super()

        @settings = Gtk::Application.default.settings

        # Add share providers
        Services::ShareService.providers.each do |provider|
          share_list_box_widget.append(ShareRow.new(provider))
        end

        Services.tts_service.signal_connect('stop') { |_, success| on_listen_end(success) }
      end

      def do_hiding
        buffer_widget.text = ''
        signal_emit('go-back', 1)
      end

      def do_showing
        Services.telemetry.capture_page_view('extracted')
      end

      def extracted_text
        buffer_widget.get_text(
          buffer_widget.start_iter,
          buffer_widget.end_iter,
          false
        )
      end

      def extracted_text=(text)
        buffer_widget.text = text
      rescue StandardError => e
        # Ignore errors
      end

      def listen
        swap_controls(true)

        lang = @settings.get_string('active-language')

        GObjectWorker.call(
          ->(*args) { Services.tts_service.generate(*args) },
          [extracted_text, lang[0, 2]],
          ->(filepath) { on_generated(filepath) }
        )
      end

      def listen_cancel
        Services.tts_service.stop_speaking
        swap_controls(false)
      end

      private

      def on_generated(filepath)
        unless filepath
          swap_controls(false)
          return
        end

        Services.tts_service.play(filepath)
      end

      def on_listen_end(success)
        signal_emit('on-listen-stop')
        swap_controls(false)
      end

      def swap_controls(state)
        # Placeholder for control swapping logic
      end

      def share_list_box_widget
        @share_list_box_widget ||= get_template_child(ExtractedPage, 'share_list_box')
      end

      def grab_btn_widget
        @grab_btn_widget ||= get_template_child(ExtractedPage, 'grab_btn')
      end

      def text_copy_btn_widget
        @text_copy_btn_widget ||= get_template_child(ExtractedPage, 'text_copy_btn')
      end

      def text_view_widget
        @text_view_widget ||= get_template_child(ExtractedPage, 'text_view')
      end

      def buffer_widget
        @buffer_widget ||= get_template_child(ExtractedPage, 'buffer')
      end
    end
  end
end
