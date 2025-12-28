# frozen_string_literal: true

# share_service.rb
#
# Copyright 2025 Andrey Maksimov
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

require 'uri'
require_relative 'telemetry'

module Frog
  module Services
    class ShareService < GLib::Object
      type_register

      define_signal('share', GLib::Type['void'], TrueClass)

      PROVIDERS = %w[email mastodon pocket instapaper reddit twitter telegram].freeze

      def initialize
        super()
        @launcher = Gtk::UriLauncher.new
      end

      def self.providers
        PROVIDERS
      end

      def share(provider, text)
        Services.telemetry.capture('share', { 'provider' => provider })
        return unless text && !text.empty?

        text = text.strip
        share_link = send("link_#{provider}", URI.encode_www_form_component(text))

        return unless share_link

        @launcher.uri = share_link
        @launcher.launch do |_launcher, result|
          begin
            success = @launcher.launch_finish(result)
            signal_emit('share', success)
          rescue StandardError
            signal_emit('share', false)
          end
        end
      rescue StandardError => e
        # Silently handle errors
      end

      private

      def link_telegram(text)
        "tg://msg_url?url=#{text}"
      end

      def link_reddit(text)
        "https://www.reddit.com/submit?title=#{text}"
      end

      def link_mastodon(text)
        "https://sharetomastodon.github.io/?title=#{text}"
      end

      def link_twitter(text)
        "https://twitter.com/intent/tweet?text=#{text}"
      end

      def link_instapaper(text)
        "https://www.instapaper.com/hello2?text=#{text}"
      end

      def link_pocket(text)
        "https://getpocket.com/save?text=#{text}"
      end

      def link_email(text)
        "mailto:?body=#{text}"
      end
    end
  end
end
