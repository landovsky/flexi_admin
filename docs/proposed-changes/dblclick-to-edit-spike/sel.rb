require 'selenium-webdriver'
BROWSER = (ARGV[0] || "chrome").to_sym
d = BROWSER == :chrome ? Selenium::WebDriver.for(:chrome, options: Selenium::WebDriver::Chrome::Options.new(args: ["--headless=new"])) : Selenium::WebDriver.for(BROWSER)
url = "file://#{File.expand_path('page.html', __dir__)}"
js_sel = <<~JS
  const el = document.getElementById(arguments[0]);
  const s = String(window.getSelection());
  let inner = '';
  try { inner = el.value.substring(el.selectionStart, el.selectionEnd); } catch(e) {}
  return [s, inner];
JS
[false, true].each do |pe|
  d.navigate.to url
  d.execute_script("document.body.classList.toggle('pe-none-mode', #{pe})")
  %w[text textarea].each do |id|
    el = d.find_element(id: id)
    d.execute_script('window.getSelection().removeAllRanges(); window.log=[]')
    d.action.double_click(el).perform; sleep 0.1
    dbl = d.execute_script(js_sel, id)
    d.execute_script('window.getSelection().removeAllRanges()')
    w = el.size.width
    d.action.move_to(el, -w/2 + 3, 0).click_and_hold.move_by(w - 6, 0).release.perform; sleep 0.1
    drag = d.execute_script(js_sel, id)
    puts "pe-none=#{pe} #{id}: dblclick sel(doc,input)=#{dbl.inspect} drag sel=#{drag.inspect} events=#{d.execute_script('return window.log').size}"
  end
end
d.quit
