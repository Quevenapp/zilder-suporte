#!/usr/bin/env bash
# Zilder Suporte: compilação para macOS (Apple Silicon), seguindo o job "build-for-macOS"
# (aarch64-apple-darwin) de .github/workflows/flutter-build.yml da tag 1.5.5, e o job da ponte
# em .github/workflows/bridge.yml.
#
# Versões (as mesmas do CI da tag 1.5.5):
#   Flutter 3.44.9 (FLUTTER_MACOS_ARM_VERSION), Rust 1.81 (MAC_RUST_VERSION),
#   flutter_rust_bridge_codegen 1.80.1, cargo-expand 1.0.95, vcpkg 9e593bb18ea69cc5095e012465dcd675a822ed0d,
#   NASM 2.16.03, MACOSX_DEPLOYMENT_TARGET 12.3.
#
# Ferramentas esperadas em ../_ferramentas (ao lado do fork):
#   flutter/      Flutter 3.44.9 (zip oficial macOS arm64)
#   vcpkg/        vcpkg no commit acima, com ./bootstrap-vcpkg.sh já rodado
#   bin/nasm      NASM 2.16.03 compilado do código-fonte (o binário oficial é x86_64)
#   cargo-bin/    cargo install --root: cargo-expand 1.0.95 e flutter_rust_bridge_codegen 1.80.1
# E do Homebrew: rustup (toolchain 1.81), cmake, pkg-config, cocoapods, gnu-sed, create-dmg.
#
# Tempo medido num Mac Apple Silicon de 10 núcleos (2026-12-10), Xcode 27.2:
#   vcpkg do zero 3 min 52 s; script com target/ e flutter/build limpos 11 min 11 s
#   (Rust 9 min 11 s). Recompilação após mudar pouca coisa: ~6 min.
#
# Uso: zilder/compila-mac.sh [pasta-de-saida]
# Saída: "<saida>/Zilder Suporte.app" (assinado ad hoc) e "<saida>/zilder-suporte-<versao>-aarch64.dmg".
set -euo pipefail

FORK="$(cd "$(dirname "$0")/.." && pwd)"
FERR="$(cd "$FORK/.." && pwd)/_ferramentas"
SAIDA="${1:-$(cd "$FORK/.." && pwd)/saida}"
APP_NOME="Zilder Suporte"
MIN_MACOS_VERSION="12.3"

export VCPKG_ROOT="$FERR/vcpkg"
export PATH="$FERR/bin:$FERR/cargo-bin/bin:$FERR/flutter/bin:/opt/homebrew/opt/rustup/bin:/opt/homebrew/bin:$PATH"
# Configuração e cache do Flutter isolados: não mexe no Flutter global da máquina.
export XDG_CONFIG_HOME="$FERR/xdg-config"
export PUB_CACHE="$FERR/pub-cache"
export RUSTUP_TOOLCHAIN=1.81
export LANG=en_US.UTF-8 # CocoaPods exige UTF-8
GNUBIN="$(brew --prefix gnu-sed)/libexec/gnubin"

cd "$FORK"
T0=$(date +%s)
etapa() { echo; echo "=== [$(( $(date +%s) - T0 ))s] $*"; }

# Arquivos que o CI altera só na hora da compilação (não fazem parte dos commits).
# Ao final, voltam ao estado do commit.
PATCH_CI=(build.py flutter/macos/Podfile Cargo.toml flutter/macos/Runner.xcodeproj/project.pbxproj
  flutter/lib/common.dart flutter/pubspec.yaml flutter/pubspec.lock
  flutter/lib/common/widgets/dialog.dart flutter/lib/desktop/pages/connection_page.dart
  flutter/macos/Podfile.lock flutter/macos/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme)
restaura() { git -C "$FORK" checkout -- "${PATCH_CI[@]}"; }
trap restaura EXIT

etapa "Versões"
flutter --version | head -1
rustc -V; cargo -V; nasm -v; cmake --version | head -1; pod --version
flutter_rust_bridge_codegen --version; cargo expand --version

etapa "Flutter: sem Swift Package Manager (como o CI arm64) e correção do binding.dart"
flutter config --no-enable-swift-package-manager >/dev/null
BINDING="$FERR/flutter/packages/flutter/lib/src/scheduler/binding.dart"
sed -i '' -e 's/^\( *\)_setFramesEnabledState(false);/\1\/\/_setFramesEnabledState(false);/' "$BINDING"
grep -n '_setFramesEnabledState(false);' "$BINDING"

etapa "Patches do CI: fontes para Flutter 3.44 e macOS mínimo $MIN_MACOS_VERSION"
PATH="$GNUBIN:$PATH" bash .github/patches/apply_flutter_3.44_source_patches.sh >/dev/null
"$GNUBIN/sed" -i -e "s/MACOSX_DEPLOYMENT_TARGET\=[0-9]*.[0-9]*/MACOSX_DEPLOYMENT_TARGET=${MIN_MACOS_VERSION}/" build.py
"$GNUBIN/sed" -i -e "s/platform :osx, '.*'/platform :osx, '${MIN_MACOS_VERSION}'/" flutter/macos/Podfile
"$GNUBIN/sed" -i -e "s/osx_minimum_system_version = \"[0-9]*.[0-9]*\"/osx_minimum_system_version = \"${MIN_MACOS_VERSION}\"/" Cargo.toml
"$GNUBIN/sed" -i -e "s/MACOSX_DEPLOYMENT_TARGET = [0-9]*.[0-9]*;/MACOSX_DEPLOYMENT_TARGET = ${MIN_MACOS_VERSION};/" flutter/macos/Runner.xcodeproj/project.pbxproj
export MACOSX_DEPLOYMENT_TARGET="$MIN_MACOS_VERSION"

etapa "Pacotes Flutter (lockfile obrigatório)"
(cd flutter && flutter pub get --enforce-lockfile)

etapa "vcpkg"
"$VCPKG_ROOT/vcpkg" install --x-install-root="$VCPKG_ROOT/installed" --clean-after-build --disable-metrics

etapa "Ponte Flutter <-> Rust (flutter_rust_bridge 1.80.1)"
flutter_rust_bridge_codegen --rust-input ./src/flutter_ffi.rs \
  --dart-output ./flutter/lib/generated_bridge.dart \
  --c-output ./flutter/macos/Runner/bridge_generated.h
cp ./flutter/macos/Runner/bridge_generated.h ./flutter/ios/Runner/bridge_generated.h

etapa "Compilação (build.py, mesmas opções do CI arm64)"
./build.py --flutter --hwcodec --unix-file-copy-paste --screencapturekit

APP="$FORK/flutter/build/macos/Build/Products/Release/$APP_NOME.app"
etapa "Assinatura ad hoc"
codesign --force --deep -s - "$APP"
codesign --verify --deep --strict "$APP"
VERSAO="$(grep -m1 '^version' Cargo.toml | cut -d'"' -f2)"

etapa "Saída em $SAIDA"
mkdir -p "$SAIDA"
rm -rf "$SAIDA/$APP_NOME.app"
ditto "$APP" "$SAIDA/$APP_NOME.app"
DMG="$SAIDA/zilder-suporte-${VERSAO}-aarch64.dmg"
rm -f "$DMG"
create-dmg --volname "$APP_NOME" --icon "$APP_NOME.app" 200 190 --hide-extension "$APP_NOME.app" \
  --window-size 800 400 --app-drop-link 600 185 --skip-jenkins "$DMG" "$SAIDA/$APP_NOME.app"

etapa "Pronto em $(( $(date +%s) - T0 ))s"
echo "$SAIDA/$APP_NOME.app"
echo "$DMG"
