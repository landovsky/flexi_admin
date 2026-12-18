# frozen_string_literal: true

require 'capybara/rspec'
require 'selenium-webdriver'

# Register headless Chrome driver (default for CI)
Capybara.register_driver :selenium_headless do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument('--headless=new')  # Use new headless mode
  options.add_argument('--no-sandbox')
  options.add_argument('--disable-dev-shm-usage')
  options.add_argument('--disable-gpu')
  options.add_argument('--window-size=1400,900')
  options.add_argument('--disable-blink-features=AutomationControlled')

  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
end

# Register headed Chrome driver for debugging (HEADED=1)
Capybara.register_driver :selenium_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument('--no-sandbox')
  options.add_argument('--disable-dev-shm-usage')
  options.add_argument('--disable-gpu')
  options.add_argument('--window-size=1400,900')
  options.add_argument('--disable-blink-features=AutomationControlled')

  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
end

# Switch driver based on environment variable
Capybara.javascript_driver = ENV['HEADED'] == '1' ? :selenium_chrome : :selenium_headless
Capybara.default_max_wait_time = 5
Capybara.server = :puma, { Silent: true }

# Enable screenshots on failure
Capybara.save_path = File.expand_path('../tmp/capybara', __dir__)

# Configure RSpec to use JavaScript driver for tests tagged with :js
RSpec.configure do |config|
  config.before(:each, type: :feature) do |example|
    if example.metadata[:js]
      Capybara.current_driver = Capybara.javascript_driver
    else
      Capybara.current_driver = :rack_test
    end
  end

  config.after(:each, type: :feature) do
    Capybara.current_driver = :rack_test
  end

  # Capybara's reset leaves sessionStorage alone, and truncation restarts ids, so the bulk-action
  # selection saved by one example (ids ["1"]) came back pre-checked in the next one, and its
  # click unchecked the box. Declared after the hook above, so it runs before it, on the JS session.
  config.after(:each, type: :feature, js: true) do
    page.execute_script('window.sessionStorage.clear(); window.localStorage.clear();')
  rescue StandardError
    nil
  end

  # Save screenshot on failure for JS tests
  config.after(:each, type: :feature) do |example|
    if example.metadata[:js] && example.exception
      meta = example.metadata
      filename = File.basename(meta[:file_path])
      line_number = meta[:line_number]
      screenshot_name = "#{filename}-#{line_number}-#{Time.now.to_i}.png"
      screenshot_path = File.join(Capybara.save_path, screenshot_name)

      page.save_screenshot(screenshot_path) if page.driver.browser.respond_to?(:save_screenshot)

      puts "\nScreenshot saved to: #{screenshot_path}"
    end
  end
end

# Chrome 15x rejects the wildcard origin Capybara 3.40 sends when it resets a session
# (CDP Storage.clearDataForOrigin, origin: '*' -> "invalid argument: * is not a valid URL"),
# which failed every JS example in its teardown. Retry with the app server's own origin.
module ChromeWildcardStorageClear
  private

  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    super('Network.clearBrowserCookies')
    server = Capybara.current_session.server
    super(cmd, **params, origin: "http://#{server.host}:#{server.port}") if server
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeWildcardStorageClear)
