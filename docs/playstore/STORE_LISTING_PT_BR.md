# Google Play Store Listing — Português (Brasil)

## Nome do app (27 / 30 caracteres)
```
Zelomuro – Privacy Guardian
```

## Descrição curta (79 / 80 caracteres)
```
Guardião de privacidade local, revisão de permissões e firewall VPN no Android.
```

## Descrição completa (≤ 4.000 caracteres)
```
Seus dados. Suas regras.

O Zelomuro é um guardião de privacidade local para Android feito para ajudar você a ver o que os apps instalados podem acessar, controlar o tráfego de saída com um firewall VPN local e manter seu histórico sob seu controle.

SEM NUVEM · SEM TELEMETRIA
• Sem conta, sem servidor, sem analytics, sem SDKs de anúncio e sem relatório remoto de falhas.
• Fontes, ícones e listas locais de rastreadores são empacotados no app, sem downloads automáticos.
• Backups em nuvem do Android e transferências de dispositivo ficam desativados.
• Preferências, regras do firewall, exceções e histórico opcional ficam em um cofre criptografado AES-256-GCM protegido pelo Android Keystore.

INVENTÁRIO DE APPS E REVISÃO DE PERMISSÕES
• Analisa os apps visíveis neste perfil usando o PackageManager do Android (sem solicitar QUERY_ALL_PACKAGES).
• Mostra permissões solicitadas e concedidas para câmera, microfone, contatos, fotos e vídeos (incluindo acesso limitado a fotos selecionadas) e localização (precisa, aproximada e em segundo plano).
• Abre os Ajustes do Android do app selecionado e atualiza automaticamente ao retornar.

FIREWALL VPN SOMENTE LOCAL
O Zelomuro usa o VpnService do Android exclusivamente no seu dispositivo para filtrar o tráfego de saída conforme suas regras:
• Regras por app vinculadas ao UID e data de instalação, preservadas em atualizações legítimas e reinícios, e limpas em caso de desinstalação ou reinstalação.
• Lista local opcional de rastreadores para bloquear consultas DNS UDP/53 não criptografadas com alertas explicáveis e botão rápido para permitir o domínio.
• Mantém o DNS do sistema da rede ativa — nunca envia tráfego para servidores do desenvolvedor nem substitui por DNS de terceiros.
• Aviso de consentimento explícito antes de ativar a VPN, notificação contínua com botão Parar e registro honesto de lacunas quando a VPN é parada ou revogada.
• Registro opcional de conexões ao vivo (apenas metadados, nunca conteúdo dos pacotes, desligado por padrão e mantido somente na memória).

TRANSPARÊNCIA SOBRE LIMITES
• Uma permissão concedida não prova o uso de sensores. Consulte o Painel de privacidade do Android para histórico de câmera e microfone.
• No Android 8–9 (API < 29), o sistema não fornece atribuição de conexão por app (getConnectionOwnerUid). Por isso, os controles por app ficam desativados nesses dispositivos, enquanto o bloqueio de rastreadores em DNS UDP/53 não criptografado continua disponível.
• A proteção contra rastreadores inspeciona apenas consultas DNS UDP/53 não criptografadas. Não inspeciona DNS Privado (DoT), DoH, DNS TCP, IPs diretos nem tráfego HTTPS/TLS criptografado.
• O Zelomuro nunca faz interceptação TLS nem instala certificados raiz personalizados.
• Apps permitidos ainda podem enviar dados aos seus destinos, e bloquear uma conexão não desfaz envios anteriores.
• Apague todos os dados locais a qualquer momento nos Ajustes, removendo os arquivos criptografados, alertas/registros da memória e a chave do Android Keystore.
```

## Notas da versão (`0.1.0+1`, ≤ 500 caracteres)
```
Lançamento inicial do Zelomuro – Privacy Guardian:
• Inventário local e revisão de permissões sensíveis (sem QUERY_ALL_PACKAGES).
• Firewall Android VpnService local com regras por app preservadas em atualizações e reinícios.
• Lista local de rastreadores para DNS UDP/53 não criptografado com alertas explicáveis e desfazer em um toque.
• Cofre AES-256-GCM no Keystore, expiração configurável, FLAG_SECURE, importação offline ECDSA P-256 e limpeza total.
• Inglês (EUA) e Português (Brasil).
```
