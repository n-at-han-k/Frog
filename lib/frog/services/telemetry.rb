# frozen_string_literal: true

# telemetry.rb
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

begin
  require 'posthog-ruby'
rescue LoadError
  # PostHog is optional
end

module Frog
  module Services
    class TelemetryService < GLib::Object
      type_register

      POSTHOG_API_KEY = 'phc_HpETCN6yQKZIr8gr6mBQTd3H0SjKUBrNMI3AizoX97f'
      POSTHOG_HOST = 'https://eu.posthog.com'

      attr_accessor :installation_id, :is_active

      def initialize
        super()
        @is_active = true
        @installation_id = nil
        @posthog = if defined?(PostHog)
                     PostHog::Client.new(
                       api_key: POSTHOG_API_KEY,
                       host: POSTHOG_HOST
                     )
                   end
      end

      def set_installation_id(installation_id)
        @installation_id = installation_id
      end

      def set_is_active(is_active)
        @is_active = is_active
      end

      def capture(event, props = nil)
        return unless @posthog && @is_active && @installation_id

        @posthog.capture(
          distinct_id: @installation_id,
          event: event,
          properties: props
        )
      rescue StandardError => e
        # Silently ignore telemetry errors
        nil
      end

      def capture_page_view(page_name)
        capture('$pageview', { '$current_url' => page_name })
      end
    end

    # Singleton instance
    def self.telemetry
      @telemetry ||= TelemetryService.new
    end
  end
end
