# Discente+

> **Um aplicativo Android independente, feito de estudantes para estudantes do IFPA, para tornar o acesso ao SIGAA rápido, bonito e prático no celular.**

⚠️ **Aviso Importante:** O **Discente+** é um projeto independente e **não possui vínculo institucional oficial com o IFPA**.

---

## Por que o Discente+ existe?

### O Problema

Quem usa o **SIGAA do IFPA** pelo celular sabe o quanto a experiência no navegador pode ser cansativa:

- A interface clássica foi pensada para telas de computador, exigindo zoom o tempo todo;
- Menus pequenos e pouco intuitivos dificultam achar informações simples;
- É preciso digitar matrícula e senha repetidamente e esperar páginas pesadas carregarem só para conferir uma nota, um horário de aula ou baixar um PDF.

### O Objetivo

O **Discente+** nasceu para resolver exatamente isso: **transformar o SIGAA em uma experiência de aplicativo Android nativa, limpa e direta ao ponto**, sem depender de mudanças nos servidores da instituição e mantendo a segurança dos seus dados em primeiro lugar.

---

## O que dá para fazer no app?

- **Portal do Discente:** Veja suas aulas do dia, todas as disciplinas com horários traduzidos automaticamente (sem precisar decifrar códigos como `24M12` de cabeça), atualizações recentes dos professores e acesso rápido ao fórum do curso.
- **Turma Virtual:** Confira a última notícia da disciplina, navegue pelos tópicos de aula, baixe materiais (PDFs, slides e arquivos), acompanhe prazos de atividades e acesse links externos ou vídeos com facilidade.
- **Participantes da Turma:** Consulte colegas e professores da disciplina.
- **Boletim de Notas:** Visualize suas notas, médias e faltas organizadas por período letivo.
- **Frequência Detalhada:** Acompanhe seu mapa de presenças e faltas por disciplina com filtros por período.
- **Comprovante de Matrícula:** Consulte os dados do seu vínculo e turmas matriculadas em uma visualização organizada.
- **Fórum do Curso:** Leia discussões, responda tópicos e publique novas mensagens diretamente pelo celular.
- **Perfil do Discente:** Visualize e atualize informações do seu perfil acadêmico.
- **Experiência Pensada para o Celular:** Opção de salvar seu acesso com segurança no próprio aparelho, telas amigáveis quando estiver sem internet ou quando o SIGAA estiver fora do ar (ex.: erro 502).

---

## 🤔 Dúvidas Frequentes: Como isso é possível? É seguro?

Essa é a principal pergunta da maioria dos alunos, e entendemos suas preocupações antes de colocar sua matrícula e senha em qualquer aplicativo. Por isso, veja você mesmo de forma simples e transparente como tudo funciona:

### 1. Como foi possível fazer um app do SIGAA IFPA se não existe uma "API oficial"?

O **Discente+** não precisou de nenhuma senha especial do servidor nem de acesso interno ao sistema do IFPA.

Por trás da interface moderna em Flutter, o aplicativo usa uma técnica chamada **arquitetura híbrida com WebView oculta**:

1. Dentro do próprio aplicativo, no seu celular, ele abre a página oficial do SIGAA (`https://sigaa.ifpa.edu.br`) em um navegador interno invisível;
2. Quando a página do SIGAA carrega, o app lê apenas as informações da tela (como seu nome, horários, notas e materiais) **diretamente no seu telefone**;
3. Em seguida, o Discente+ pega esses dados e desenha telas modernas, leves e adaptadas para o toque no Android;
4. Quando você toca em um botão (como abrir uma turma, baixar um PDF ou responder no fórum), o app apenas repassa esse comando para a sua sessão oficial do SIGAA.

Ou seja: **para o servidor do IFPA, é exatamente como se você estivesse acessando o site oficial pelo navegador do celular, só que com uma interface muito melhor.**

### 2. É seguro? Alguém consegue ver minha senha ou minhas notas?

**Sim, é seguro. E não, ninguém pode acessar sua senha ou ver suas notas.** O Discente+ foi projetado para que seus dados nunca saiam do seu controle:

- **Conexão direta com o IFPA:** Seu login é enviado **diretamente** para o endereço oficial `https://sigaa.ifpa.edu.br`. Suas credenciais **não passam por nenhum servidor intermediário**.
- **Sem banco de dados externo:** Não existe servidor próprio do Discente+ armazenando sua matrícula, senha, notas, frequência ou documentos. Todo o processamento das páginas acontece localmente no seu celular.
- **Senha protegida com criptografia no aparelho:** Se você escolher a opção de salvar sua matrícula e senha para entrar mais rápido nas próximas vezes, a senha é guardada no próprio telefone usando armazenamento seguro criptografado do sistema (`flutter_secure_storage`). Você pode apagar seus dados salvos a qualquer momento na tela de Login ou em **Configurações**.
- **Código aberto (Open Source):** Todo o código-fonte do aplicativo está aberto aqui neste repositório. Qualquer pessoa com conhecimento técnico pode auditar o código para confirmar exatamente o que o app faz.
- **Sobre as notificações:** O único recurso externo conectado ao app é o *Firebase Cloud Messaging*, usado exclusivamente para enviar avisos gerais sobre o próprio aplicativo (como novidades ou alertas de atualização), sem enviar nenhum dado acadêmico ou informação pessoal sua. Se preferir, você pode desativar os avisos gerais em **Configurações**.

### 3. Então como funciona na prática?

1. Você entra com sua matrícula e senha do SIGAA;
2. O app faz login direto no site oficial do IFPA dentro de uma sessão privada no seu aparelho;
3. As páginas antigas do portal são convertidas em tempo real em telas nativas rápidas e fáceis de usar.

---

## Como baixar e instalar (Usuários)

- **Requisitos recomendados:** Celular com **Android 12 ou superior** (`minSdk 31`).
- **Download:** Confira a aba [**Releases**](../../releases) deste repositório para baixar a versão mais recente do arquivo `.apk` quando disponível.
- **Instalação:** Após baixar o `.apk`, abra o arquivo no seu celular e, se o Android solicitar, autorize a instalação de aplicativos daquela fonte (navegador ou gerenciador de arquivos).


> Na primeira abertura, o app exibe um guia rápido explicando as permissões (como armazenamento para salvar seus PDFs/comprovantes em Downloads e notificações para avisos gerais).

---

## 🛠️ Para Desenvolvedores (Como compilar localmente)

Se você quiser estudar o código, contribuir ou gerar sua própria build:

### Pré-requisitos

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (compatível com Dart `^3.11.3`)
- Android SDK (`compileSdk 37`, `minSdk 31`, Java 17)
- [FlutterFire CLI](https://firebase.google.com/docs/flutter/setup) (caso deseje habilitar notificações com seu próprio projeto Firebase)

### Passo a passo

```bash
# 1. Clone o repositório
git clone https://github.com/chr-silva/discenteplus.git
cd discenteplus

# 2. Instale as dependências
flutter pub get

# 3. Configure os arquivos do Firebase (ignorados do repositório por segurança)
# Gera lib/firebase_options.dart, firebase.json e android/app/google-services.json
flutterfire configure

# 4. Execute em um dispositivo/emulador Android ou gere o APK
flutter run
# ou: flutter build apk --release
```

---

## 🤝 Créditos

- **Idealização e Desenvolvimento:** [Christian Silva](https://github.com/chr-silva)
- **Design, Sugestões de UI/UX e Testadores Alpha:** Todos os colegas e estudantes listados na tela de **Créditos** dentro do aplicativo, que testaram as versões iniciais e ajudaram a lapidar a experiência.

---

<p align="center">
  Feito com 💚 por estudantes do IFPA.
</p>
