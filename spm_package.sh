#!/bin/bash
# ./spm_package.sh                      Build and export a complete local Swift package.
# ./spm_package.sh QCloudQuic Tquic     Rebuild selected binary targets.
set -euo pipefail
cd "$(dirname "$0")"
exec python3 - "$@" <<'PYTHON'
import concurrent.futures
import functools
import json
import os
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path.cwd()
IOS = ('iphoneos', 'iphonesimulator')
APPLE = (*IOS, 'macosx')
ARCHS = {'iphoneos': ('arm64',), 'iphonesimulator': ('arm64', 'x86_64'), 'macosx': ('arm64', 'x86_64')}
PLATFORM = {'iphoneos': 'ios', 'iphonesimulator': 'ios-simulator', 'macosx': 'macos'}
BUNDLE_PLATFORM = {'iphoneos': 'iPhoneOS', 'iphonesimulator': 'iPhoneSimulator', 'macosx': 'MacOSX'}
# Fixed third-party binaries are inputs. All other targets are built from the repository.
VENDOR = {'MSDKDns_C11', 'TencentCloudLogProducer'}
QUIC = {'QCloudQuic': ('Tquic', 'QuicFramework'), 'QCloudQuicV83': ('TquicV83', 'QuicFrameworkv83')}
ADDONS = {
    'QCloudHTTPDNSLoader': ('QCloudCore', 'DNSLoader'),
    'QCloudTrackBeacon': ('QCloudTrack', 'Beacon'),
    'QCloudTrackCLS': ('QCloudTrack', 'Cls'),
}
INTEL_SIM = {'QCloudTrackCLS', 'TencentCloudLogProducer', *QUIC, 'Tquic', 'TquicV83'}
MINIMUM = {'QCloudHTTPDNSLoader': '11.0', 'QCloudQuic': '10.0'}


def run(*args, **kwargs):
    subprocess.run(args, check=True, **kwargs)


def output(*args):
    return subprocess.check_output(args, text=True).strip()


@functools.lru_cache(None)
def sdk_info(sdk):
    return (output('xcrun', '--sdk', sdk, '--show-sdk-path'),
            output('xcrun', '--sdk', sdk, '--show-sdk-version'))


def classes(module):
    return ROOT / module / 'Classes'


@functools.lru_cache(None)
def version(module):
    folder = classes(module)
    if module == 'QCloudCore':
        folder /= 'Base'
    source = (folder / (module + 'Version.m')).read_text()
    match = re.search(module + r'ModuleVersion\s*=\s*@"(\d+\.\d+\.\d+)"', source)
    if not match:
        sys.exit(f'Missing {module}ModuleVersion in {folder}')
    return match[1]


def files(name, sdk):
    # Keep Transfer independent from full COSXML. Track and Core are shared by the add-ons.
    if name in ADDONS:
        parent, folder = ADDONS[name]
        paths = (classes(parent) / folder).glob('*')
    elif name == 'QCloudCore':
        paths = (classes(name) / 'Base').rglob('*')
    elif name == 'QCloudCOSXML':
        paths = classes(name).rglob('*')
    else:
        module, folders = {
            'QCloudCOSXMLTransfer': ('QCloudCOSXML', ('Transfer', 'Base')),
            'QCloudTrack': ('QCloudTrack', ('Default',)),
            'QCloudQuic': ('QCloudQuic', ('QCloudBase',)),
            'QCloudQuicV83': ('QCloudQuic', ('QCloudBase',)),
        }[name]
        base = classes(module)
        paths = [*base.glob('*'), *(p for folder in folders for p in (base / folder).rglob('*'))]
    selected = [p for p in paths if p.suffix in ('.h', '.m', '.mm', '.c')
                and not (sdk == 'macosx' and 'QCloudNetDetect' in p.parts)]
    return sorted(selected, key=lambda p: str(p).lower())


def module_name(name):
    if name in QUIC:
        return 'QCloudQuic'
    return 'QCloudCOSXML' if name == 'QCloudCOSXMLTransfer' else name


def prefix(sdk):
    ui = 'Cocoa' if sdk == 'macosx' else 'UIKit'
    return f'''#ifdef __OBJC__
#import <{ui}/{ui}.h>
#else
#ifndef FOUNDATION_EXPORT
#if defined(__cplusplus)
#define FOUNDATION_EXPORT extern "C"
#else
#define FOUNDATION_EXPORT extern
#endif
#endif
#endif

'''


def public_headers(name, sdk, dest):
    module = module_name(name)
    headers = dest / 'Headers'
    headers.mkdir()
    (dest / 'Modules').mkdir()
    if name in ADDONS:
        parent, _ = ADDONS[name]
        umbrella = name + '.h'
        for p in files(name, sdk):
            if p.suffix == '.h':
                (headers / p.name).write_text(f'#import <{parent}/{p.name}>\n')
        with (headers / umbrella).open('a') as out:
            for p in sorted(headers.glob('*.h')):
                if p.name != umbrella:
                    out.write(f'#import <{name}/{p.name}>\n')
    else:
        umbrella = module + '-umbrella.h'
        imports = [prefix(sdk)]
        for p in files(name, sdk):
            if p.suffix == '.h':
                shutil.copy(p, headers)
                imports.append(f'#import "{p.name}"\n')
        imports.append(f'\nFOUNDATION_EXPORT double {module}VersionNumber;\n'
                       f'FOUNDATION_EXPORT const unsigned char {module}VersionString[];\n\n')
        # Make the original module expose optional APIs only when their implementation is linked.
        for addon, (parent, _) in ADDONS.items():
            if parent != module or sdk == 'macosx':
                continue
            for p in files(addon, sdk):
                if p.suffix == '.h':
                    (headers / p.name).write_text(
                        f'#if __has_include(<{addon}/{addon}.h>)\n{p.read_text()}\n#endif\n')
                    imports.append(f'#import "{p.name}"\n')
        (headers / umbrella).write_text(''.join(imports))
    (dest / 'Modules/module.modulemap').write_text(
        f'framework module {module} {{\n  umbrella header "{umbrella}"\n  export *\n  module * {{ export * }}\n}}\n')


def dependencies(name, sdk):
    if name in QUIC:
        return ['-F', classes('QCloudQuic') / QUIC[name][1]]
    if name == 'QCloudTrackBeacon':
        folder = classes('QCloudTrack') / 'BeaconFramework/COSBeaconAPI_Base.xcframework'
    elif name == 'QCloudHTTPDNSLoader':
        folder = ROOT / 'Vendor/MSDKDns_C11.xcframework'
    elif name == 'QCloudTrackCLS':
        folder = ROOT / 'Vendor/TencentCloudLogProducer.xcframework'
    else:
        return []
    entries = plistlib.loads((folder / 'Info.plist').read_bytes())['AvailableLibraries']
    variant = 'simulator' if sdk == 'iphonesimulator' else ''
    entry, = [i for i in entries if i['SupportedPlatform'] == 'ios' and i.get('SupportedPlatformVariant', '') == variant]
    path = folder / entry['LibraryIdentifier']
    if name == 'QCloudTrackCLS':
        return ['-I', path / 'Headers', '-I', path / 'Headers/TencentCloudLogProducer']
    return ['-F', path]


def compile_slice(name, sdk, dest, work, minimum):
    module = module_name(name)
    folder = work / 'include'
    names = [name]
    if module == 'QCloudCOSXML':
        names.append('QCloudCore')
    elif name in ADDONS:
        names.append(ADDONS[name][0])
    sdk_path, sdk_version = sdk_info(sdk)
    # Keep __FILE__ useful for SDK logs without shipping the build machine's path.
    args = [CLANG, '-isysroot', sdk_path, '-Os', '-fmodules', '-fblocks', '-fno-common',
            f'-ffile-prefix-map={ROOT}=.',
            '-fmodules-cache-path=' + str(BUILD / 'modules'), '-DNS_BLOCK_ASSERTIONS=1',
            '-I', folder, '-I', ROOT / 'SPMLinkShim/include', *dependencies(name, sdk)]
    for dep in names:
        include = folder / module_name(dep)
        include.mkdir(parents=True)
        for p in files(dep, sdk):
            if p.suffix == '.h':
                (include / p.name).symlink_to(p)
        args += ['-I', include]
    pch = work / 'prefix.h'
    pch.write_text(prefix(sdk))
    sources = [p for p in files(name, sdk) if p.suffix != '.h']
    if name not in ADDONS:
        # Preserve the standard framework version symbols alongside the SDK version APIs.
        vers = work / (module + '_vers.c')
        vers.write_text(f'const unsigned char {module}VersionString[] = "{version(module)}";\n'
                        f'const double {module}VersionNumber = 1.0;\n')
        sources.append(vers)
    objects = []
    for arch in (('x86_64',) if name in INTEL_SIM and sdk == 'iphonesimulator' else ARCHS[sdk]):
        floor = minimum
        if arch == 'arm64' and sdk != 'iphoneos':
            floor = '11.0' if sdk == 'macosx' else '14.0'
        target = arch + '-apple-' + ('macos' if sdk == 'macosx' else 'ios') + floor
        if sdk == 'iphonesimulator':
            target += '-simulator'
        print(f'Building {name} for {target}', flush=True)
        objdir = work / arch
        objdir.mkdir()

        def compile_one(source):
            obj = objdir / (source.name + '.o')
            flags = [] if source.suffix == '.c' else ['-fobjc-arc', '-fobjc-weak', '-include', pch]
            if source.suffix == '.mm':
                flags.append('-std=gnu++17')
            run(*args, '-target', target, *flags, '-c', source, '-o', obj)
            return str(obj)

        with concurrent.futures.ThreadPoolExecutor(max_workers=min(8, os.cpu_count() or 1)) as pool:
            paths = list(pool.map(compile_one, sources))
        listing = objdir / 'objects.txt'
        listing.write_text('\n'.join(paths) + '\n')
        # Retain categories, +load and classes looked up by name without requiring -ObjC.
        obj = work / (arch + '.o')
        run('xcrun', 'ld', '-r', '-arch', arch, '-platform_version', PLATFORM[sdk],
            floor, sdk_version, '-filelist', listing, '-o', obj)
        objects.append(obj)
    run('xcrun', 'lipo', '-create', *objects, '-output', dest / module)


def make_framework(name):
    module = module_name(name)
    sdks = APPLE if module in ('QCloudCore', 'QCloudCOSXML') else IOS
    args = []
    for sdk in sdks:
        work = BUILD / name / sdk
        framework = work / (module + '.framework')
        dest = framework / 'Versions/A' if sdk == 'macosx' else framework
        dest.mkdir(parents=True)
        resources = dest
        if sdk == 'macosx':
            resources = dest / 'Resources'
            resources.mkdir()
            (framework / 'Versions/Current').symlink_to('A')
            for entry in ('Headers', 'Modules', 'Resources', module):
                (framework / entry).symlink_to('Versions/Current/' + entry)
        minimum = '10.12' if sdk == 'macosx' else MINIMUM.get(name, '9.0')
        public_headers(name, sdk, dest)
        compile_slice(name, sdk, dest, work, minimum)
        info = dict(CFBundleExecutable=module, CFBundleIdentifier='com.tencent.cos.' + module,
                    CFBundleName=module, CFBundlePackageType='FMWK', CFBundleVersion='1',
                    CFBundleShortVersionString=version(ADDONS[name][0] if name in ADDONS else module),
                    CFBundleSupportedPlatforms=[BUNDLE_PLATFORM[sdk]])
        info['LSMinimumSystemVersion' if sdk == 'macosx' else 'MinimumOSVersion'] = minimum
        (resources / 'Info.plist').write_bytes(plistlib.dumps(info))
        if module == 'QCloudCOSXML':
            shutil.copy(ROOT / 'QCloudCOSXML/PrivacyInfo.xcprivacy', resources)
        elif name == 'QCloudTrackCLS':
            shutil.copy(classes('QCloudTrack') / 'Cls/PrivacyInfo.xcprivacy', resources)
        args += ['-framework', framework]
    create(name, args)


def create(name, args):
    run('xcodebuild', '-create-xcframework', *args, '-output', XC / (name + '.xcframework'))


def make_tquic(name, folder):
    source = classes('QCloudQuic') / folder / 'Tquic.framework'
    args = []
    for sdk, arch in zip(IOS, ('arm64', 'x86_64')):
        dest = BUILD / name / sdk / source.name
        dest.mkdir(parents=True)
        for item in ['Headers', 'Modules']:
            shutil.copytree(source / item, dest / item)
        shutil.copy(source / 'Info.plist', dest)
        run('xcrun', 'lipo', source / 'Tquic', '-thin', arch, '-output', dest / 'Tquic')
        args += ['-framework', dest]
    create(name, args)


def make_beacon():
    name = 'COSBeaconAPI_Base'
    source = classes('QCloudTrack') / 'BeaconFramework' / (name + '.xcframework')
    shutil.copytree(source, XC / source.name, symlinks=True)
    for info in (XC / source.name).glob('*/*.framework/Info.plist'):
        run('plutil', '-replace', 'CFBundleExecutable', '-string', name, info)


def validate(name, folder):
    entries = plistlib.loads((folder / 'Info.plist').read_bytes())['AvailableLibraries']
    expected = {('ios', '', 'arm64'), ('ios', 'simulator', 'x86_64')}
    if name not in INTEL_SIM:
        expected.add(('ios', 'simulator', 'arm64'))
    if name in ('QCloudCore', 'QCloudCOSXML', 'QCloudCOSXMLTransfer'):
        expected.update(('macos', '', arch) for arch in ARCHS['macosx'])
    for item in entries:
        platform = item['SupportedPlatform']
        path = folder / item['LibraryIdentifier'] / item['LibraryPath']
        if path.suffix == '.framework':
            if path.stem in ('QCloudCOSXML', 'QCloudTrackCLS', 'MSDKDns_C11'):
                assets = path / 'Resources' if platform == 'macos' else path
                plistlib.loads((assets / 'PrivacyInfo.xcprivacy').read_bytes())
            path = path / path.stem
        for arch in item['SupportedArchitectures']:
            expected.discard((platform, item.get('SupportedPlatformVariant', ''), arch))
            symbols = subprocess.check_output(['nm', '-arch', arch, '-g', path], text=True, stderr=subprocess.PIPE)
            if name not in INTEL_SIM and re.search(r'Tquic|QCloudQuic|LogProducerClient|TencentCloudLogProducer|_SSL_|_curl_', symbols):
                sys.exit(f'{name} ({arch}): unexpected Quic or CLS dependency')
            if name in ('QCloudCore', 'QCloudCOSXML', 'QCloudCOSXMLTransfer', 'QCloudTrack'):
                if '_QCloudIsDebug' not in symbols:
                    sys.exit(f'{name} ({arch}): missing Debug configuration bridge')
    if expected:
        sys.exit(f'{name}: missing slices {expected}')


def distribute(package):
    archive = BUILD / f"qcloud-sdk-ios-{version('QCloudCOSXML')}-spm.zip"
    # zip -y preserves the relative symlinks in native macOS frameworks.
    run('zip', '-qry', archive, package.name, cwd=BUILD)
    run('unzip', '-tqq', archive)
    return archive


def main():
    manifest = json.loads(output('swift', 'package', 'dump-package'))
    declared = {t['name']: Path(t['path']) for t in manifest['targets'] if t['type'] == 'binary'}
    wanted = set(sys.argv[1:]) or set(declared)
    if not declared or wanted - declared.keys():
        sys.exit('Unknown or missing binary target: ' + str(wanted - declared.keys()))
    package = XC.parent
    XC.mkdir(parents=True)
    for file in ('Package.swift', 'README.md'):
        shutil.copy(ROOT / file, package)
    for directory in ('SPMAdapters', 'SPMLinkShim', 'Vendor'):
        shutil.copytree(ROOT / directory, package / directory, symlinks=True,
                        ignore=shutil.ignore_patterns('.DS_Store'))

    # Regenerate module declarations and implementation together.
    for addon, (parent, _) in ADDONS.items():
        if addon in wanted:
            wanted.add(parent)
    for wrapper, (binary, folder) in QUIC.items():
        if wanted.intersection({wrapper, binary}):
            wanted.update((wrapper, binary))
            make_tquic(binary, folder)
    if 'COSBeaconAPI_Base' in wanted:
        make_beacon()
    wrappers = {'QCloudCore', 'QCloudCOSXML', 'QCloudCOSXMLTransfer', 'QCloudTrack', *ADDONS, *QUIC}
    for name in sorted(wanted & wrappers):
        make_framework(name)
    for name, path in declared.items():
        if name not in wanted and name not in VENDOR:
            shutil.copytree(ROOT / path, package / path, symlinks=True)
        validate(name, package / path)
    print(f'Validated {len(declared)} binary targets', flush=True)
    output('swift', 'package', '--package-path', package, '--scratch-path', BUILD / 'swift', 'describe')
    archive = distribute(package) if len(sys.argv) == 1 else None

    # Only install a validated build. Keep the previous slice until its replacement is ready.
    (ROOT / 'XCFrameworks').mkdir(exist_ok=True)
    for name in sorted(wanted - VENDOR):
        dest = ROOT / declared[name]
        backup = BUILD / ('previous-' + dest.name)
        if dest.exists():
            dest.rename(backup)
        try:
            (package / declared[name]).rename(dest)
        except OSError:
            if backup.exists():
                backup.rename(dest)
            raise
    if archive:
        dest = ROOT / 'output' / archive.name
        dest.parent.mkdir(exist_ok=True)
        archive.replace(dest)
        print(f'Swift package: {dest}')
        print(output('shasum', '-a', '256', dest))


CLANG = output('xcrun', '--find', 'clang')
(ROOT / '.spm-build').mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=ROOT / '.spm-build') as tmp:
    BUILD = Path(tmp)
    XC = BUILD / 'qcloud-sdk-ios/XCFrameworks'
    main()
PYTHON
