ObjC.import("Cocoa");
ObjC.import("WebKit");

var app = $.NSApplication.sharedApplication;
var delegate = $.NSObject.alloc.init;
var window = null;

delegate.applicationDidFinishLaunching = function () {
  app.setActivationPolicy($.NSApplicationActivationPolicyRegular);

  var style = $.NSWindowStyleMaskTitled |
    $.NSWindowStyleMaskClosable |
    $.NSWindowStyleMaskMiniaturizable |
    $.NSWindowStyleMaskResizable;

  var frame = $.NSMakeRect(0, 0, 1200, 820);
  window = $.NSWindow.alloc.initWithContentRectStyleMaskBackingDefer(
    frame,
    style,
    $.NSBackingStoreBuffered,
    false
  );

  window.setTitle("Tawk.to");
  window.center;
  window.makeKeyAndOrderFront(null);

  var config = $.WKWebViewConfiguration.alloc.init;
  var webView = $.WKWebView.alloc.initWithFrameConfiguration(
    window.contentView.bounds,
    config
  );
  webView.setAutoresizingMask(
    $.NSViewWidthSizable | $.NSViewHeightSizable
  );

  var url = $.NSURL.URLWithString("https://dashboard.tawk.to/");
  var request = $.NSURLRequest.requestWithURL(url);
  webView.loadRequest(request);

  window.contentView.addSubview(webView);
  app.activateIgnoringOtherApps(true);
};

delegate.applicationShouldTerminateAfterLastWindowClosed = function () {
  return true;
};

app.setDelegate(delegate);
app.run;
