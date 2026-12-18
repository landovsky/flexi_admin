# Disabled vs enabled twin of each control; real-ish input via WebDriver pointer actions.
require 'selenium-webdriver'
browser = (ARGV[0] || 'safari').to_sym
d = browser == :chrome ? Selenium::WebDriver.for(:chrome, options: Selenium::WebDriver::Chrome::Options.new(args: ['--headless=new'])) : Selenium::WebDriver.for(browser)
puts "#{browser} #{d.capabilities.browser_version}"
d.navigate.to "file://#{File.expand_path('safari.html', __dir__)}"
%w[text textarea select checkbox button date].flat_map { |i| [i, "#{i}_en"] }.push('span').each do |id|
  d.execute_script('window.ev=[]')
  el = d.find_element(id: id)
  begin
    d.action.move_to(el).pointer_down(:left).pointer_up(:left).pause(duration: 0.05).pointer_down(:left).pointer_up(:left).perform
    sleep 0.3
    puts format('%-12s %s', id, d.execute_script('return window.ev').join(' '))
  rescue => e
    puts format('%-12s ERROR %s', id, e.class.name.split('::').last)
  end
  d.execute_script('document.activeElement && document.activeElement.blur()')
end
d.quit
