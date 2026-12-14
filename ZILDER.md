# Zilder Suporte

Programa de suporte remoto do Zilder: o cliente baixa, abre e já vê o ID e a senha,
sem configurar nada. É uma cópia do [RustDesk](https://github.com/rustdesk/rustdesk)
**1.5.5** (tag `1.5.5`), licenciado sob a **AGPL-3.0** (veja `LICENCE`), com o servidor
do Zilder embutido.

## O que foi mudado

Toda mudança no código está marcada com o comentário `Zilder Suporte:`
(`grep -rn "Zilder Suporte:"`).

| O quê | Onde | Por quê |
|---|---|---|
| Servidor `remoto.zilder.com.br` e chave pública do Zilder (a chave só na compilação, pelo segredo `ZILDER_RS_PUB_KEY`) | `libs/hbb_common/src/config.rs` (`RENDEZVOUS_SERVERS`, `RS_PUB_KEY`) | Conectar no servidor RustDesk OSS do Zilder sem configurar nada |
| Nome do app "Zilder Suporte" | `libs/hbb_common/src/config.rs` (`APP_NAME`) | Pasta de configuração, logs, IPC e processo próprios, separados de um RustDesk instalado |
| Opções embutidas | `src/common.rs` (`load_zilder_suporte_settings`, chamada no início de `load_custom_client`) | Só receber suporte, rede travada e escondida, sem atualização do RustDesk. O `custom.txt` do RustDesk é assinado com a chave do plano pago deles e não serve aqui |
| Crédito e link para o código | `flutter/lib/desktop/pages/desktop_setting_page.dart` (aba Sobre) | Crédito ao RustDesk e AGPL-3.0 |
| Nome, bundle id `br.com.queven.zildersuporte`, esquema de URL `zildersuporte://` | `flutter/macos/Runner/Configs/AppInfo.xcconfig`, `flutter/macos/Runner.xcodeproj/project.pbxproj`, `flutter/macos/Runner/Info.plist` | App próprio no macOS, sem tomar os links `rustdesk://` |
| Ícones | `res/`, `flutter/macos/Runner/AppIcon.icns`, `flutter/assets/icon.svg` | Gerados de `zilder/icone-app.svg` com `zilder/gera-icones.sh`; o nome e o logo do RustDesk são marca deles |
| Caminho do `.app` | `build.py` (`build_flutter_dmg`) | O `.app` passou a se chamar `Zilder Suporte.app` |
| Ícone e nome no `.exe` do Windows | `flutter/windows/runner/resources/app_icon.ico` (cópia de `res/icon.ico`), `flutter/windows/runner/Runner.rc` (`CompanyName`, `FileDescription`, `ProductName`) | O `rustdesk.exe` mostrava o ícone e o nome do RustDesk no Explorer e na barra de tarefas |

### Chave do servidor

A chave pública do servidor do Zilder **não fica no código**: `RS_PUB_KEY` lê a variável `ZILDER_RS_PUB_KEY` na compilação (`option_env!`). No GitHub Actions ela vem do segredo do repositório com o mesmo nome, e o build falha se o segredo faltar. Compilado sem ela, o programa abre mas não conecta no servidor do Zilder.

### Opções embutidas (`src/common.rs`)

| Mapa | Opção | Valor | Efeito |
|---|---|---|---|
| `HARD_SETTINGS` | `conn-type` | `incoming` | Só a tela de ID e senha, sem "controlar outro computador" (`config::is_incoming_only`) |
| `HARD_SETTINGS` | `disable-account` | `Y` | Sem login de conta (`config::is_disable_account`) |
| `BUILTIN_SETTINGS` | `hide-network-settings` | `Y` | Esconde a aba Rede |
| `BUILTIN_SETTINGS` | `hide-server-settings` | `Y` | Esconde "Servidor de ID/Relay" |
| `BUILTIN_SETTINGS` | `hide-proxy-settings` | `Y` | Esconde o proxy |
| `BUILTIN_SETTINGS` | `hide-websocket-settings` | `Y` | Esconde "Usar WebSocket" |
| `BUILTIN_SETTINGS` | `register-device` | `N` | Sem servidor de API: sem heartbeat nem login (`Config::no_register_device`) |
| `OVERWRITE_SETTINGS` | `custom-rendezvous-server` | `remoto.zilder.com.br` | Servidor travado: não dá para trocar nem por arquivo de configuração |
| `OVERWRITE_SETTINGS` | `relay-server` | `remoto.zilder.com.br` | Relay travado (porta 21117) |
| `OVERWRITE_SETTINGS` | `key` | chave pública do Zilder | Chave travada |
| `OVERWRITE_SETTINGS` | `allow-websocket` | `N` | WebSocket desligado e travado |
| `OVERWRITE_SETTINGS` | `allow-auto-update` | `N` | Sem atualização automática |
| `OVERWRITE_LOCAL_SETTINGS` | `enable-check-update` | `N` | Sem checagem de versão no GitHub do RustDesk |

Como o nome do app não é "RustDesk", o próprio RustDesk já trata o programa como cliente
customizado (`is_custom_client`): a checagem e a instalação de atualizações do RustDesk ficam
desligadas no código deles.

## Como compilar (macOS, Apple Silicon)

```sh
zilder/compila-mac.sh            # saída em ../saida
```

O script segue o job `build-for-macOS` (aarch64) de `.github/workflows/flutter-build.yml` e o job
da ponte em `.github/workflows/bridge.yml`, com as mesmas versões: Flutter 3.44.9, Rust 1.81,
flutter_rust_bridge_codegen 1.80.1, cargo-expand 1.0.95, vcpkg `9e593bb1`, NASM 2.16.03,
macOS mínimo 12.3. O cabeçalho do script lista as ferramentas e onde ficam. Os ajustes que o CI
faz só na hora da compilação (Flutter 3.44, macOS 12.3) são aplicados e depois desfeitos.

A saída é `Zilder Suporte.app`, assinado só ad hoc (`codesign -s -`), e um `.dmg` simples.
A assinatura com Developer ID e a notarização ficam para a próxima etapa.

Para regerar os ícones depois de trocar `zilder/icone-app.svg`: `zilder/gera-icones.sh`.

## Como compilar (Windows x64, no GitHub Actions)

O workflow `.github/workflows/zilder-windows.yml` roda só à mão (`gh workflow run zilder-windows.yml`)
ou num push de tag `v*`. Ele segue o job `build-for-windows-flutter` (x64) e a ponte de
`zilder/workflows-originais/`, com as versões que o RustDesk usa no Windows x64: Flutter 3.24.5 com o
engine próprio deles, ponte gerada com Flutter 3.22.3, Rust 1.75. Sem assinatura, sem segredos e sem
publicar nada. Os artefatos do run:

- `zilder-suporte-<versão>-x86_64-exe`: `.exe` portátil (autoextraível), sem assinatura;
- `zilder-suporte-<versão>-x64-msix`: pacote MSIX sem assinatura, montado por `zilder/msix/gera-msix.ps1`
  com o manifesto `zilder/msix/AppxManifest.xml` (identidade provisória `Quevenapp.ZilderSuporte`,
  `CN=Quevenapp`; trocar pelos valores do Partner Center antes de enviar à Store);
- `zilder-suporte-<versão>-x86_64-pasta`: a pasta do programa, sem empacotar.

## Submódulo `libs/hbb_common`

A mudança do servidor e do nome está num commit local do submódulo (branch `zilder-suporte`).
Quando o código for publicado, o `hbb_common` também precisa ir para um repositório nosso,
com `.gitmodules` apontando para ele.
