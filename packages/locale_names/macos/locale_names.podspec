Pod::Spec.new do |s|
  s.name             = 'locale_names'
  s.version          = '1.0.0'
  s.summary          = 'Native language names provided by the operating system.'
  s.description      = <<-DESC
Native language names provided by the operating system.
                       DESC
  s.homepage         = 'https://github.com/AdguardTeam/trusttunnel-flutter-client'
  s.license          = { :type => 'Proprietary' }
  s.author           = { 'AdGuard' => 'devnull@adguard.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'locale_names/Sources/locale_names/**/*.swift'
  s.dependency 'FlutterMacOS'
  s.platform         = :osx, '13.0'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
