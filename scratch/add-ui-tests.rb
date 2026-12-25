require 'xcodeproj'
p = Xcodeproj::Project.open('CampusPass.xcodeproj')
app = p.targets.find { |t| t.name == 'CampusPass' }
t = p.new_target(:ui_test_bundle, 'UI', :ios, '17.0')
g = p.new_group('UI', 'scratch')
t.add_file_references([g.new_file('PhotoUITests.swift')])
t.add_dependency(app)
t.build_configurations.each { |c| c.build_settings.merge!('TEST_TARGET_NAME' => 'CampusPass', 'PRODUCT_BUNDLE_IDENTIFIER' => 'com.nyuchi.scratch.ui', 'GENERATE_INFOPLIST_FILE' => 'YES', 'SWIFT_VERSION' => '5.0', 'PRODUCT_NAME' => 'UI') }
p.save
s = Xcodeproj::XCScheme.new
s.add_build_target(app); s.add_test_target(t); s.set_launch_target(app)
s.save_as(p.path, 'UI')
