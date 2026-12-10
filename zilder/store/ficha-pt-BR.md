# Ficha da Microsoft Store (pt-BR): Zilder Suporte

Produto no Partner Center: 9NH52X8PFNNV.

## Descrição

O Zilder Suporte é o programa de suporte remoto da equipe do Zilder.

Como funciona:
1. Abra o Zilder Suporte.
2. Passe o ID e a senha que aparecem na tela para o técnico do Zilder, pela conversa em suporte.zilder.com.br ou pelo WhatsApp.
3. O técnico vê a sua tela e ajuda a resolver, com você acompanhando tudo.

Você no controle:
• O técnico só acessa com a senha que aparece na sua tela, e ela muda a cada sessão.
• Fechou o programa, o acesso termina na hora.
• Não precisa configurar nada: o programa já vem pronto para falar com o suporte do Zilder.
• A conexão é criptografada de ponta a ponta.

As janelas de administrador do Windows (o aviso "Deseja permitir que este aplicativo faça alterações?") só podem ser respondidas por você, na frente do computador.

O Zilder Suporte é baseado no RustDesk, um programa livre (licença AGPL-3.0). Código-fonte: https://github.com/Quevenapp/zilder-suporte

## Novidades desta versão

Primeira versão do Zilder Suporte.

## Recursos do produto

- Acesso remoto só com a senha que aparece na sua tela
- Senha nova a cada sessão
- Já vem configurado para o suporte do Zilder
- Conexão criptografada de ponta a ponta
- Você vê tudo o que o técnico faz

## Termos de pesquisa (até 7)

suporte remoto; acesso remoto; Zilder; suporte técnico; área de trabalho remota; assistência remota; Quéven

## Outros campos

- Direitos autorais: © 2026 Quéven
- Desenvolvido por: Quéven
- Site: https://zilder.com.br/

## Notas para a certificação (Opções de envio)

Zilder Suporte is the remote-support client of Zilder (a business management service by Quéven). It is a fork of the open-source RustDesk 1.5.5 (AGPL-3.0, source: https://github.com/Quevenapp/zilder-suporte) with our own server embedded and the app restricted to receiving support only: it cannot control other computers.

runFullTrust is required because the app is a Win32 desktop application that captures the screen and injects mouse/keyboard input during a support session that the user starts and authorizes. A technician can only connect when the user gives them the ID and the one-time password shown in the app; the password changes every session and closing the app ends access. The app does not install services or drivers and has no unattended access.

How to test: open the app; it shows an ID and a one-time password and the status "Pronto" (ready), registered on our server remoto.zilder.com.br. No account or login is needed.
