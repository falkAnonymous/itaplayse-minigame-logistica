#!/usr/bin/env bash
# Build reproduzível do APK "Itaplayse Minigame Logística" (Quest, arm64).
# Rota: Godot 4.3 export Android + incorporação manual do plugin Meta
# (Godot OpenXR Vendors 3.0.1). O build Gradle padrão não é usado porque,
# neste ambiente, o Java não consegue baixar dependências atrás do proxy;
# todos os downloads aqui são via curl.
# Uso: bash build.sh   (ferramentas ficam em ../quest-logistica-tools)
set -euo pipefail
BASE="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$BASE/../quest-logistica-tools"
DL="$TOOLS/dl"
mkdir -p "$DL"
export JAVA_HOME="$TOOLS/jdk17"
export ANDROID_HOME="$TOOLS/android-sdk"
export PATH="$JAVA_HOME/bin:$PATH"
GODOT="$TOOLS/godot/Godot_v4.3-stable_linux.x86_64"
APK_FINAL="$BASE/ItaplayseMinigameLogistica.apk"

# --- ferramentas (curl) ---
[ -f "$DL/godot.zip" ] || curl -L --fail -o "$DL/godot.zip" https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip
[ -x "$GODOT" ] || { mkdir -p "$TOOLS/godot"; unzip -o -q "$DL/godot.zip" -d "$TOOLS/godot"; chmod +x "$GODOT"; }
if [ ! -f "$HOME/.local/share/godot/export_templates/4.3.stable/android_debug.apk" ]; then
  [ -f "$DL/templates.tpz" ] || curl -L --fail -o "$DL/templates.tpz" https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz
  mkdir -p "$HOME/.local/share/godot/export_templates/4.3.stable"
  (cd "$HOME/.local/share/godot/export_templates/4.3.stable" && unzip -o -q -j "$DL/templates.tpz" "templates/android_*" "templates/version.txt")
fi
if [ ! -x "$JAVA_HOME/bin/java" ]; then
  [ -f "$DL/jdk17.tar.gz" ] || curl -L --fail -o "$DL/jdk17.tar.gz" "https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse"
  mkdir -p "$JAVA_HOME" && tar -xzf "$DL/jdk17.tar.gz" -C "$JAVA_HOME" --strip-components=1
fi
# Android SDK manual (build-tools + platform), sem sdkmanager
if [ ! -x "$ANDROID_HOME/build-tools/34.0.0/aapt2" ]; then
  [ -f "$DL/build-tools_r34-linux.zip" ] || curl -L --fail -o "$DL/build-tools_r34-linux.zip" https://dl.google.com/android/repository/build-tools_r34-linux.zip
  mkdir -p "$ANDROID_HOME/build-tools/34.0.0"
  unzip -o -q "$DL/build-tools_r34-linux.zip" -d "$TOOLS/bt-tmp"
  cp -r "$TOOLS/bt-tmp/android-14/." "$ANDROID_HOME/build-tools/34.0.0/"
fi
if [ ! -f "$ANDROID_HOME/platforms/android-34/android.jar" ]; then
  [ -f "$DL/platform-34-ext7_r03.zip" ] || curl -L --fail -o "$DL/platform-34-ext7_r03.zip" https://dl.google.com/android/repository/platform-34-ext7_r03.zip
  mkdir -p "$ANDROID_HOME/platforms"
  unzip -o -q "$DL/platform-34-ext7_r03.zip" -d "$TOOLS/plat-tmp"
  cp -r "$TOOLS/plat-tmp/android-34" "$ANDROID_HOME/platforms/"
fi
[ -f "$DL/apktool.jar" ] || curl -L --fail -o "$DL/apktool.jar" https://github.com/iBotPeaches/Apktool/releases/download/v2.10.0/apktool_2.10.0.jar

mkdir -p "$HOME/.android" "$HOME/.config/godot"
[ -f "$HOME/.android/debug.keystore" ] || "$JAVA_HOME/bin/keytool" -genkeypair -alias androiddebugkey -keypass android \
  -keystore "$HOME/.android/debug.keystore" -storepass android \
  -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000
python3 - "$JAVA_HOME" "$ANDROID_HOME" <<'PY'
import pathlib, sys
p = pathlib.Path.home()/".config/godot/editor_settings-4.3.tres"
s = p.read_text() if p.exists() else '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
for chave, valor in [("export/android/java_sdk_path", sys.argv[1]),
                     ("export/android/android_sdk_path", sys.argv[2]),
                     ("export/android/debug_keystore", str(pathlib.Path.home()/".android/debug.keystore"))]:
    linhas = [l for l in s.splitlines() if not l.startswith(chave)]
    linhas.append(f'{chave} = "{valor}"')
    s = "\n".join(linhas) + "\n"
p.write_text(s)
PY

# Claude (01/01/2027): leva a luva modelada para o jogo atual e importa.
# Sem os arquivos, o jogo usa a mão anterior.
LUVA="$BASE/novo-jogo/jogo/assets/kit-escala"
mkdir -p "$BASE/jogo/modelos"
for lado in direita esquerda; do
  if [ -f "$LUVA/mao-$lado.glb" ]; then
    cp "$LUVA/mao-$lado.glb" "$BASE/jogo/modelos/mao-luva-$lado.glb"
  fi
done
# Caminhões e prateleiras modelados, no lugar dos deformados.
for modelo in caminhao-bau-novo caminhao-doca rack-cheio; do
  origem="$BASE/novo-jogo/jogo/assets/caminhao-e-racks/$modelo.glb"
  if [ -f "$origem" ]; then cp "$origem" "$BASE/jogo/modelos/$modelo.glb"; fi
done
# Mesa (nome novo, para não cair no arquivo antigo), empilhadeira e prateleira.
if [ -f "$LUVA/mesa-conferencia.glb" ]; then
  cp "$LUVA/mesa-conferencia.glb" "$BASE/jogo/modelos/mesa-conferencia-nova.glb"
fi
for modelo in empilhadeira-nova prateleira-missao; do
  origem="$BASE/novo-jogo/jogo/assets/empilhadeira-e-prateleira/$modelo.glb"
  if [ -f "$origem" ]; then cp "$origem" "$BASE/jogo/modelos/$modelo.glb"; fi
done
"$GODOT" --headless --path "$BASE/jogo" --import || true

# --- 1) export base do Godot (sem Gradle/plugin; entra na etapa 2) ---
cd "$BASE/jogo"
cp export_presets.cfg /tmp/preset.bak
sed -i 's/gradle_build\/use_gradle_build=true/gradle_build\/use_gradle_build=false/; s/xr_features\/enable_meta_plugin=true/xr_features\/enable_meta_plugin=false/; s/xr_features\/xr_mode=1/xr_features\/xr_mode=0/' export_presets.cfg
mv addons /tmp/addons-bak; rm -rf .godot/extension_list.cfg
"$GODOT" --headless --export-debug "Meta Quest" "$TOOLS/base.apk" || true
mv /tmp/addons-bak addons; cp /tmp/preset.bak export_presets.cfg
test -f "$TOOLS/base.apk"

# --- 2) incorporar plugin Meta/OpenXR ---
rm -rf "$TOOLS/apk-dec"
"$JAVA_HOME/bin/java" -jar "$DL/apktool.jar" d -f -o "$TOOLS/apk-dec" "$TOOLS/base.apk"
# _cl_ com --xr_mode_openxr (gerado uma vez pelo export Gradle do Godot;
# se não existir, monta o arquivo binário equivalente)
if [ -f "$BASE/jogo/android/build/assets/_cl_" ]; then
  cp "$BASE/jogo/android/build/assets/_cl_" "$TOOLS/apk-dec/assets/_cl_"
else
  python3 -c "import struct,pathlib; a=[b'--xr_mode_openxr',b'--use_immersive']; pathlib.Path('$TOOLS/apk-dec/assets/_cl_').write_bytes(struct.pack('<I',len(a))+b''.join(struct.pack('<I',len(x))+x for x in a))"
fi
python3 - "$BASE" "$TOOLS" <<'PY'
import pathlib, zipfile, sys
base, tools = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
dec = tools/"apk-dec"
aar = base/"jogo/addons/godotopenxrvendors/.bin/android/debug/godotopenxrmeta-debug.aar"
with zipfile.ZipFile(aar) as z:
    for nome in z.namelist():
        if nome.startswith("jni/arm64-v8a/") and nome.endswith(".so"):
            (dec/"lib/arm64-v8a"/pathlib.Path(nome).name).write_bytes(z.read(nome))
        elif nome == "assets/addons/godotopenxrvendors/plugin.gdextension":
            d = dec/"assets/addons/godotopenxrvendors/plugin.gdextension"
            d.parent.mkdir(parents=True, exist_ok=True); d.write_bytes(z.read(nome))
        elif nome == "classes.jar":
            (tools/"plugin-classes.jar").write_bytes(z.read(nome))
m = dec/"AndroidManifest.xml"; s = m.read_text()
# INTERNET: necessária para o servidor local do modo projeção (rede local)
# RECORD_AUDIO: sem declarar, o Quest pode recusar gravar com microfone
# dentro do app (gravação do sistema falhando/sem opção) — v2.5.
s = s.replace('<uses-feature android:glEsVersion',
 '<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>\n    <uses-permission android:name="android.permission.RECORD_AUDIO"/>\n    <uses-feature android:glEsVersion', 1)
# Remove permissao duplicada/quebrada que o export do Godot gera
# (<uses-permission xmlns:n1="android" n1:name=.../>) — manifesto invalido
# pode fazer o sistema recusar recursos como gravacao com microfone.
import re as _re
s = _re.sub(r'\s*<uses-permission xmlns:n1="android"[^>]*/>', '', s)
s = s.replace('<uses-feature android:glEsVersion="0x00030000" android:required="true"/>',
 '<uses-feature android:glEsVersion="0x00030000" android:required="true"/>\n    <uses-feature android:name="android.hardware.vr.headtracking" android:required="true" android:version="1"/>')
meta = ('<meta-data android:name="org.godotengine.plugin.v2.GodotOpenXRMeta" android:value="org.godotengine.openxr.vendors.meta.GodotOpenXRMeta"/>'
        '<meta-data android:name="com.oculus.supportedDevices" android:value="quest2|questpro|quest3"/>'
        '<meta-data android:name="com.oculus.vr.focusaware" android:value="true"/>')
s = s.replace('<meta-data android:name="org.godotengine.editor.version" android:value="4.3.0.stable"/>',
              '<meta-data android:name="org.godotengine.editor.version" android:value="4.3.0.stable"/>' + meta)
s = s.replace('<category android:name="android.intent.category.LAUNCHER"/>\n            </intent-filter>',
 '<category android:name="android.intent.category.LAUNCHER"/></intent-filter>'
 '<intent-filter><action android:name="android.intent.action.MAIN"/>'
 '<category android:name="android.intent.category.LAUNCHER"/>'
 '<category android:name="com.oculus.intent.category.VR"/>'
 '<category android:name="org.khronos.openxr.intent.category.IMMERSIVE_HMD"/></intent-filter>', 1)
m.write_text(s)
PY
rm -rf "$TOOLS/dex-out"; mkdir -p "$TOOLS/dex-out"
"$ANDROID_HOME/build-tools/34.0.0/d8" --lib "$ANDROID_HOME/platforms/android-34/android.jar" \
  --output "$TOOLS/dex-out" "$TOOLS/plugin-classes.jar" || true
"$JAVA_HOME/bin/java" -jar "$DL/apktool.jar" b -o "$TOOLS/merged-unsigned.apk" "$TOOLS/apk-dec"
cp "$TOOLS/dex-out/classes.dex" "$TOOLS/classes5.dex"
(cd "$TOOLS" && zip -q merged-unsigned.apk classes5.dex && rm classes5.dex)
"$ANDROID_HOME/build-tools/34.0.0/zipalign" -f 4 "$TOOLS/merged-unsigned.apk" "$TOOLS/merged-aligned.apk"
"$ANDROID_HOME/build-tools/34.0.0/apksigner" sign --ks "$HOME/.android/debug.keystore" \
  --ks-pass pass:android --key-pass pass:android --out "$APK_FINAL" "$TOOLS/merged-aligned.apk"
rm -f "$APK_FINAL.idsig"
"$ANDROID_HOME/build-tools/34.0.0/apksigner" verify "$APK_FINAL"
ls -lh "$APK_FINAL"
