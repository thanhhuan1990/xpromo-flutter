Pod::Spec.new do |s|
  s.name             = 'xpromo'
  s.version          = '1.1.0'
  s.summary          = 'Quảng bá chéo các app của HuanHuynh (iOS).'
  s.homepage         = 'https://github.com/thanhhuan1990/xpromo-flutter'
  s.license          = { :type => 'Proprietary' }
  s.author           = { 'HuanHuynh' => 'thanhhuan1990@gmail.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'xpromo/Sources/xpromo/**/*.swift'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
end
