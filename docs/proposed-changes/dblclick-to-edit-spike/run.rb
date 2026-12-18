require 'selenium-webdriver'
browser = (ARGV[0] || 'chrome').to_sym
opts = browser == :chrome ? Selenium::WebDriver::Chrome::Options.new(args: (ENV['HEADED'] ? [] : ['--headless=new'])) : nil
d = opts ? Selenium::WebDriver.for(browser, options: opts) : Selenium::WebDriver.for(browser)
puts "#{browser} #{d.capabilities.browser_version}"
url = "file://#{File.expand_path('page.html', __dir__)}"
ids = %w[text number date textarea select checkbox radio file readonly button fsinput link span]
[false, true].each do |pe|
  d.navigate.to url
  d.execute_script("document.body.classList.toggle('pe-none-mode', #{pe})")
  res = ids.map do |id|
    d.execute_script('window.log=[]')
    el = d.find_element(id: id)
    d.action.double_click(el).perform
    sleep 0.15
    l = d.execute_script('return window.log')
    sel = d.execute_script('return String(window.getSelection())')
    "#{id}: #{l.empty? ? 'NO EVENT' : "target=#{l[0]['target'].to_s.empty? ? '(wrapper)' : l[0]['target']}"}#{sel.empty? ? '' : " sel=#{sel.inspect}"}"
  end
  puts "pointer-events:none on disabled = #{pe}"; res.each { |r| puts "  #{r}" }
end
d.quit
