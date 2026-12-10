# PedroOS como app do Android (APK)

## Instalar no celular
1. Copie o APK mais novo (`PedroOS-1.1.apk`) para o celular (ou baixe direto nele).
2. Toque no arquivo. Na primeira vez o Android pede para **permitir instalar apps desta fonte**
   (Chrome, Arquivos, Drive... depende de onde você abriu): permita e volte.
3. Instalar. O ícone **PedroOS** aparece com os outros apps.

O PedroOS instalado é separado do projeto aberto no editor Godot do celular: tem a sua
própria pasta de arquivos, sessão e apps da loja (comece instalando de novo pela PedroStore).

## Atualizar
Um APK novo com o **mesmo `version/code` maior** e **a mesma chave** instala por cima e
mantém tudo (arquivos, apps, sessão). Se a chave for outra, o Android recusa e seria
preciso desinstalar (perdendo os dados). Por isso a chave fica guardada com o Pedro.

## Gerar o APK (para quem for gerar de novo)
- Godot 4.7.2 + modelos de exportação 4.7.2 (Editor > Gerenciar modelos de exportação).
- Android SDK com build-tools (35) e um JDK 17 ou mais novo; caminhos em
  Editor > Configurações do editor > Exportar > Android.
- Preset "Android" já está em `export_presets.cfg`: só arm64-v8a, sem Gradle, tela cheia,
  internet/rede, ícones em `icone/`. `tests/`, `docs/` e `sdk/` ficam de fora; `loja/`
  (catálogo offline) e `sons/` vão junto.
- A chave de assinatura **não** fica no repositório. Passe por variáveis de ambiente:

```
GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/caminho/pedroos-release.keystore
GODOT_ANDROID_KEYSTORE_RELEASE_USER=pedroos
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<senha>
godot --headless --path . --export-release "Android" build/PedroOS.apk
```

- A cada versão nova: aumente `version/code` (1, 2, 3...) e ajuste `version/name`.

## Diferenças no Android
- **Música da abertura atrasada?** Menu iniciar > "Atraso do som (abertura)" (cada toque soma; até 2 s) e "Ver abertura agora" para conferir.
- **Importar** (Música, Imagens) abre o seletor de arquivos do próprio Android: não precisa
  de permissão de armazenamento. O seletor pode devolver endereços `content://` sem nome;
  o PedroFS tira o nome do endereço e, se não houver extensão, descobre o tipo pelo conteúdo.
- Rede (PedroNet) e PedroStore usam a permissão de internet.
