require 'selenium-webdriver'
BROWSER = (ARGV[0] || "chrome").to_sym
d = BROWSER == :chrome ? Selenium::WebDriver.for(:chrome, options: Selenium::WebDriver::Chrome::Options.new(args: ["--headless=new"])) : Selenium::WebDriver.for(BROWSER)
d.navigate.to "file://#{File.expand_path('page.html', __dir__)}"
d.execute_script(<<~JS)
  window.ev=[];
  ['pointerdown','pointerup','mousedown','mouseup','click','dblclick','contextmenu'].forEach(t =>
    document.getElementById('f').addEventListener(t, e => ev.push(t + '@' + (e.target.id || e.target.className || e.target.tagName) + (e.detail ? '#' + e.detail : ''))));
JS
%w[text select checkbox button textarea].each do |id|
  d.execute_script('window.ev=[]')
  d.action.double_click(d.find_element(id: id)).perform; sleep 0.1
  puts "#{id}: #{d.execute_script('return window.ev').join(' ')}"
end
d.quit
