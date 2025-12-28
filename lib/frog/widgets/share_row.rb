# frozen_string_literal: true

# share_row.rb
#
# Copyright 2023-2025 Andrey Maksimov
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

module Frog
  module Widgets
    class ShareRow < Gtk::ListBoxRow
      type_register

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/share_row.ui")
          bind_template_child('box')
          bind_template_child('image')
          bind_template_child('label')
          bind_template_callback('_on_released') { |row| row.on_released }
        end
      end

      attr_reader :provider_name

      def initialize(provider_name)
        super()
        @provider_name = provider_name || 'email'

        box.tooltip_text = "Share via #{@provider_name.capitalize}"
        label.label = @provider_name.capitalize
        image.set_from_icon_name("share-#{@provider_name.downcase}-symbolic")
      end

      def on_released
        activate_action('window.share', GLib::Variant.new('s', @provider_name))
      end

      private

      def box
        @box ||= get_template_child(ShareRow, 'box')
      end

      def image
        @image ||= get_template_child(ShareRow, 'image')
      end

      def label
        @label ||= get_template_child(ShareRow, 'label')
      end
    end
  end
end
