# Thunder Cloud

[![Build Status](https://travis-ci.org/3sidedcube/ThunderCloud.svg?branch=master)](https://travis-ci.org/3sidedcube/ThunderCloud) [![Swift 5.5](http://img.shields.io/badge/swift-5.5-brightgreen.svg)](https://swift.org/blog/swift-5-5-released/) [![Apache 2](https://img.shields.io/badge/license-Apache%202-brightgreen.svg)](LICENSE.md)

Thunder Cloud is the controlling SDK for displaying iOS app content hosted using 3SIDEDCUBE’s Storm. Thunder Cloud displays content in an iOS app based on a series of JSON files, assets and localisations downloaded from your Storm CMS environment. A demo project for what Storm is all about, and what it can do is [here](https://github.com/3sidedcube/iOS-Storm-Demo).

### The CMS

With Storm all the content to be displayed by Thunder Cloud is hosted by our CMS solution. Publishing content is handled by our back end system which is quick and easy to use, and allows updating your app content at any time.

The content from your CMS will be available once you have setup your app correctly in Xcode with the required SDKs, and the app has downloaded its bundle.

### The SDKs

Thunder Cloud relies on 4 separate SDKs made by us for:

- Displaying table views: [Thunder Table](https://github.com/3sidedcube/iOS-ThunderTable)
- Handling web requests: [Thunder Request](https://github.com/3sidedcube/iOS-ThunderRequest)
- General useful tools: [Thunder Basics](https://github.com/3sidedcube/iOS-ThunderBasics/tree/master/ThunderBasics)
- Displaying collection views [Thunder Collection](https://github.com/3sidedcube/iOS-ThunderCollection)

These 4 SDKs can all be used separately for easy rendering and setup of table views, handling web requests, utilities and easy rendering of collection views. However, together they help us, and you, to render your application content.

# Installation

Add the package with Swift Package Manager, either in Xcode (File › Add Package Dependencies…) or in a `Package.swift`:

```swift
.package(url: "https://github.com/3sidedcube/ThunderCloud.git", from: "27.1.0")
```

`ThunderCloud` is a dynamic library product. Add it to your app target with **Embed & Sign**; other targets that use it (frameworks, app extensions, test bundles) link it without embedding, so the app loads a single copy.

ThunderCloud brings in ThunderBasics, ThunderRequest, ThunderTable, ThunderCollection and Baymax as package dependencies. They are dynamic too, so embed them in the app alongside ThunderCloud.

## After installation

- Add the run script in [RunScript.txt](RunScript.txt) to your app target as its own Run Script phase, before Compile Sources. It downloads the Storm bundle and runs [AppThinner](#appthinner) over it. The script writes into your project folder, so turn off User Script Sandboxing for the target (`ENABLE_USER_SCRIPT_SANDBOXING = NO`).
- Within the run script make sure to change the baseFolder parameter to the correct folder name for your project.
- Add the following required fields to your Info.plist file:

```
 TSCAPIVersion : <Current API Version> *
      TSCAppId : <Your App Id> *
    TSCBaseURL : "https://<Your Id>.cubeapis.com" *
```

These values will be provided to you when setting up your app in the CMS.

- Finally, import ThunderCloud into your app delegate file `@import ThunderCloud;` or `import ThunderCloud` if you're using swift, and then add the following line to the `application:didFinishLaunchingWithOptions:` method:

`window.rootViewController = AppViewController()`

Your project will then compile and run, and as long as you have content set up in the CMS will look all nice and pretty!

Alternatively you can subclass your `AppDelegate` from `TSCAppDelegate` and we will take care of the rest.

## AppThinner

AppThinner moves the Storm bundle's images (`name_x1.png`, `name_x2.png`, `name_x3.png`) into a `Bundle.xcassets` asset catalog, so the App Store can thin them per device, and deletes the originals along with the Android-only `_x0.75` and `_x1.5` sizes. ThunderCloud looks for a bundle image in that catalog first and falls back to the raw bundle file, so an app still works without it, just larger.

AppThinner ships as source in [Tools/AppThinner](Tools/AppThinner) and is compiled on the Mac running the build, so it runs natively on Apple silicon with no Rosetta. [RunScript.txt](RunScript.txt) builds it from Xcode's package checkout:

```sh
bash "${BUILD_DIR%/Build/*}/SourcePackages/checkouts/ThunderCloud/Tools/build-appthinner.sh" "$PROJECT_DIR/AppThinner"
"$PROJECT_DIR/AppThinner" -i "$PROJECT_DIR/$baseFolder/$bundleFolder/content" -o "$PROJECT_DIR/$baseFolder/Bundle.xcassets"
```

[`build-appthinner.sh`](Tools/build-appthinner.sh) compiles the single source file with `xcrun --sdk macosx swiftc`, clearing the iOS build settings Xcode exports to Run Script phases. It deliberately doesn't use `swift build`, which would resolve ThunderCloud's whole package graph and write a `.build` folder into Xcode's checkout. It only recompiles when the source changes, so it costs nothing on most builds. Add `AppThinner` to your `.gitignore`.

If you build with `xcodebuild -clonedSourcePackagesDirPath <dir>`, the checkout is at `<dir>/checkouts/ThunderCloud` instead.

The package also vends AppThinner as an executable product, which is handy when working on the tool itself:

```sh
swift build -c release --product AppThinner
.build/release/AppThinner -i <bundle>/content -o <project>/Bundle.xcassets
```

# Code Examples

### Overriding how a Storm View displays content

Sometimes the views that we have provided will just not be enough for you, and so you might want to override how we display your CMS content. To do this is simple enough - just add code similar to the following before setting the window's `rootViewController`:

`StormObjectFactory.shared.override(class: ImageListItem.self, with: MyCustomImageListItem.self)`

### Adding native content

And of course sometimes you'll want to have native content for an app, which is not supported under our CMS system, but still have it linked up to other pages in the CMS. To do this we can add the following before we initialise our TSCAppViewController:

`StormGenerator.register(viewControllerClass: NativeViewController.self, forNativePageName: “native_page”)`
There are multiple ways to override the native behaviour of Thunder Cloud, more of which can be seen in the [Storm Demo Project](https://github.com/3sidedcube/iOS-Storm-Demo)

### Supporting Background Content Downloads

There are two mechanisms for background content downloads:

- `content-available` notifications
- background interval refresh APIs

Neither of these two features will work out of the box, below are the requirements for enabling each. For both of these you will need to enable the "background fetch" background mode in your project settings, as bundles may take longer to download than the time allocated by the system.

#### Content-Available nofications

Firstly, the server team will need to enable content-available notifications for the CMS/App you are using. The app side changes that you will need to make are:

1. Enable the remote notifications capability in Xcode
1. Make sure if you have already enabled this and override the `application(_:didReceiveRemoteNotification:fetchCompletionHandler:)` method, that you call `super` within that method so `ThunderCloud` has the opportunity to handle the notification.
1. Make sure wherever you are requesting notification permissions you request a token using `UIApplication.shared.registerForRemoteNotifications()` regardless of if the user gives you permission or not. This is because we will ALWAYS get a token back if we have content-available push entitlement available (you can send the user a silent push even if they've disabled push notifications).

#### Background Refresh

This uses different methods on iOS 13 and iOS 12 due to new APIs added by Apple in iOS 13, however this is all hidden within `ThunderCloud` so you don't need to worry about supporting them independently.

1. Add the `BGTaskSchedulerPermittedIdentifiers` key to your info.plist:

```
<key>BGTaskSchedulerPermittedIdentifiers</key>
<array>
	<string>com.3sidedcube.thundercloud.contentrefresh</string>
</array>
```

2. Somewhere in your code, make sure to call: 

```
override func applicationDidEnterBackground(_ application: UIApplication) {
    super.applicationDidEnterBackground(application)
    ContentController.shared.scheduleBackgroundUpdates()
}
```

We recommend doing this from the `applicationDidEnterBackground` method on your `AppDelegate`. Custom intervals can be provided to this method.

# License

See [LICENSE.md](LICENSE.md)
