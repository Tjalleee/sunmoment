# Adds the WidgetKit extension "SunMomentWidget" (app/ios/SunMomentWidget/)
# to the Xcode project and embeds it in the app. Run ONCE, on a Mac or in
# the iOS workflow (input "widget"), from app/ios:
#
#   gem install xcodeproj        # comes with CocoaPods
#   ruby tool/add_widget_target.rb
#
# Then build, and commit the changed Runner.xcodeproj/project.pbxproj.
# Running it again changes nothing (it stops when the target exists).
#
# Written without a Mac (internal notes, 2e). Run once, on 3 November 2026 in
# the iOS workflow: the target is in Runner.xcodeproj/project.pbxproj in
# the repository since then (review 6, §20.1). Kept as a check only: the
# first job of .github/workflows/ios.yml fails when the target is missing,
# and this script must say "already in the project". It uses the
# xcodeproj gem (github.com/CocoaPods/Xcodeproj), so the project file is
# written by the same library CocoaPods uses, not by hand.
#
# Before a SIGNED build: switch on "App Groups" with group.app.sunmoment0 for
# the identifiers app.sunmoment0 and app.sunmoment0.widget (Apple Developer
# portal), else signing fails on the entitlements set below.
require 'xcodeproj'

ios = File.expand_path('..', __dir__)
project = Xcodeproj::Project.open(File.join(ios, 'Runner.xcodeproj'))
if project.targets.any? { |t| t.name == 'SunMomentWidget' }
  puts 'SunMomentWidget is already in the project.'
  exit 0
end
runner = project.targets.find { |t| t.name == 'Runner' } or abort 'No Runner target'

widget = project.new_target(:app_extension, 'SunMomentWidget', :ios, '15.0', nil, :swift)
# Flutter builds Debug, Release and Profile: the extension needs all three.
unless widget.build_configurations.any? { |c| c.name == 'Profile' }
  widget.add_build_configuration('Profile', :release)
end

group = project.main_group.new_group('SunMomentWidget', 'SunMomentWidget')
widget.add_file_references([group.new_reference('SunMomentWidget.swift')])
widget.add_resources([group.new_reference('PrivacyInfo.xcprivacy')])
group.new_reference('Info.plist')
group.new_reference('SunMomentWidget.entitlements')

runner_configs = runner.build_configurations.to_h { |c| [c.name, c] }
widget.build_configurations.each do |c|
  # Flutter's xcconfig (FLUTTER_BUILD_NAME and FLUTTER_BUILD_NUMBER for
  # the version in Info.plist), as the app uses.
  base = runner_configs[c.name]&.base_configuration_reference
  c.base_configuration_reference = base if base
  s = c.build_settings
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'app.sunmoment0.widget'
  s['INFOPLIST_FILE'] = 'SunMomentWidget/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['CODE_SIGN_ENTITLEMENTS'] = 'SunMomentWidget/SunMomentWidget.entitlements'
  s['SWIFT_VERSION'] = '5.0'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['SKIP_INSTALL'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = [
    '$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'
  ]
end

# The app: its App Group (the widget reads what the app copies there).
project.main_group.find_subpath('Runner', false)&.new_reference('Runner.entitlements')
runner.build_configurations.each do |c|
  c.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

# Build the extension with the app and embed it in PlugIns.
runner.add_dependency(widget)
embed = runner.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
file = embed.add_file_reference(widget.product_reference, true)
file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
# Before Flutter's "Thin Binary" script, or Xcode reports a dependency
# cycle in the Runner target.
phases = runner.build_phases
phases.delete(embed)
thin = phases.index { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
phases.insert(thin || phases.length, embed)

project.save
puts 'Added SunMomentWidget. Build, then commit Runner.xcodeproj/project.pbxproj.'
