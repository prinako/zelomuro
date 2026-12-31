# Política de Privacidade — Zelomuro – Privacy Guardian

**Data de vigência:** 30 de dezembro de 2026  
**ID do aplicativo:** `online.prinako.zelomuro`  
**Desenvolvedor:** Prinako  
**Site de referência:** `zelomuro.prinako.online` (confirme a posse do domínio antes de publicar)

## 1. Coleta Zero de Dados

O Zelomuro **não** coleta, transmite, armazena em servidores externos, vende ou compartilha quaisquer dados pessoais ou do dispositivo.

- Sem contas ou login.
- Sem servidores backend ou processamento em nuvem.
- Sem analytics, telemetria, SDKs de anúncio ou relatório remoto de falhas.
- Sem configuração remota, verificação de atualizações ou download automático de listas.

## 2. Como os Dados Permanecem no Seu Dispositivo

Todas as informações processadas pelo Zelomuro permanecem exclusivamente no seu dispositivo Android:

- **Inventário e permissões**: Lidos localmente via `PackageManager` do Android e mantidos apenas na memória para exibição e comparação de mudanças.
- **Cofre local criptografado**: Preferências, regras do firewall, exceções de domínio, listas opcionais importadas e histórico opcional de mudanças ficam criptografados localmente com AES-256-GCM e chave protegida pelo Android Keystore.
- **Registro opcional de fluxos**: Desligado por padrão. Quando ativado, mantém até 500 registros de metadados apenas na memória (nunca conteúdo de pacotes).
- **Backups desativados**: Backups em nuvem e transferências entre dispositivos estão desativados (`allowBackup="false"`).

## 3. Uso de `VpnService` e da Permissão `INTERNET`

O Zelomuro solicita `android.permission.INTERNET` **exclusivamente** para que o `VpnService` do Android encaminhe tráfego de apps permitidos por sockets protegidos ao destino real escolhido pelo app, após ativação explícita do firewall.

- O Zelomuro nunca opera um servidor VPN remoto.
- O Zelomuro nunca redireciona tráfego para DNS de terceiros.
- O Zelomuro nunca realiza interceptação TLS nem instala certificados raiz personalizados.
- O Zelomuro não faz requisições de saída próprias.

## 4. Outras Permissões

- `ACCESS_NETWORK_STATE`: Lê localmente o tipo de rede ativa e os servidores DNS do sistema.
- `FOREGROUND_SERVICE` / `FOREGROUND_SERVICE_SPECIAL_USE` (`vpn`): Mantém o firewall local iniciado pelo usuário ativo com notificação contínua visível e botão Parar.
- `POST_NOTIFICATIONS`: Permissão opcional no Android 13+ para exibir a notificação de status do firewall.

O Zelomuro **não** solicita `QUERY_ALL_PACKAGES`, localização, câmera, microfone, contatos ou acesso amplo ao armazenamento.

## 5. Importação Offline de Regras

Caso você importe uma lista personalizada de rastreadores, o seletor nativo do Android (`ACTION_OPEN_DOCUMENT`) é utilizado localmente. O arquivo é validado offline via assinatura ECDSA P-256 e esquema; em caso de falha, as regras anteriores permanecem inalteradas.

## 6. Retenção e Exclusão

Você controla seu histórico local nos **Ajustes**:

- Configure expiração automática (`24 horas`, `7 dias` ou `30 dias`) e limite de entradas (`100`, `500` ou `1.000`).
- Pause o registro de eventos a qualquer momento.
- Oculte o Zelomuro nos Recentes e bloqueie capturas de tela (`FLAG_SECURE`).
- Toque em **Apagar todos os dados salvos** para sobrescrever e remover os arquivos criptografados do cofre, limpar alertas/registros/regras da memória e apagar a chave do Android Keystore. Desinstalar o app também remove todos os dados locais.

## 7. Contato

Dúvidas ou relatos de privacidade podem ser enviados em `https://github.com/prinako/zelomuro/issues`.

URL pública (GitHub Pages): `https://prinako.github.io/zelomuro/privacy.html`.
