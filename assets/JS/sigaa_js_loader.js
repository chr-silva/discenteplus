/**
 * Classificador de telas do SIGAA executado dentro da WebView após cada carregamento.
 *
 * Retorna uma chave de rota (ex: 'login', 'portal', 'turma_virtual', 'notas')
 * consumida por `home_page.dart` para decidir qual parser e tela nativa exibir.
 * A ordem das verificações importa porque o JSF/RichFaces reutiliza a mesma URL
 * (`discente.jsf`) em múltiplas subtelas.
 */
(function() {
    var urlAtual = (window.location.href || '').toLowerCase();
    var tituloCache = null;
    var textoCache = null;
    var htmlCache = null;

    function getTitulo() {
        if (tituloCache === null) tituloCache = (document.title || '').toLowerCase();
        return tituloCache;
    }

    function getTexto() {
        if (textoCache === null) textoCache = (document.body ? document.body.innerText : '') || '';
        return textoCache.toLowerCase();
    }

    function getHtml() {
        if (htmlCache === null) {
            htmlCache = (document.documentElement ? document.documentElement.innerHTML : '').toLowerCase();
        }
        return htmlCache;
    }

    // 1. Fórum lista e novo tópico
    var formListagem = document.getElementById('listagem');
    var actionListagem = formListagem ? formListagem.getAttribute('action') : '';
    if (actionListagem && actionListagem.indexOf('ForumCurso/listar.jsf') !== -1) {
        return 'forum_lista';
    }

    var formNovoTopico = document.getElementById('form');
    var actionNovoTopico = formNovoTopico ? formNovoTopico.getAttribute('action') : '';
    if (urlAtual.indexOf('forumcurso/novo.jsf') !== -1 ||
        (actionNovoTopico && actionNovoTopico.indexOf('ForumCurso/novo.jsf') !== -1) ||
        document.getElementById('form:cadTopicos')) {
        return 'forum_novo_topico';
    }

    // 2. Perfil do discente
    if (urlAtual.indexOf('perfil.jsf') !== -1 || document.querySelector('form[action*="perfil.jsf"]')) {
        return 'perfil_discente';
    }

    // 3. Portal discente
    if (document.getElementById('menu:form_menu_discente') || document.getElementById('form-portal-discente')) {
        return 'portal';
    }

    // 4. Frequência detalhada
    var freqFormAction = document.querySelector(
        'form[action*="frequenciaDetalhada"], form[action*="mapaDetalhado"], form[action*="mapadetalhado"]'
    );
    var freqBolaVermelha = !!document.querySelector('img[src*="bola_vermelha"]');
    var freqSelectPeriodo = false;
    var freqSelects = document.querySelectorAll('select');
    for (var fs = 0; fs < freqSelects.length; fs++) {
        var optsFs = freqSelects[fs].options;
        var limiteFs = Math.min(optsFs ? optsFs.length : 0, 8);
        for (var fo = 0; fo < limiteFs; fo++) {
            if (/\d{4}\s*[.\-]\s*[12]/.test((optsFs[fo] && optsFs[fo].text) || '')) {
                freqSelectPeriodo = true;
                break;
            }
        }
        if (freqSelectPeriodo) break;
    }

    if (urlAtual.indexOf('frequenciadetalhada') !== -1 ||
        urlAtual.indexOf('mapadetalhado') !== -1 ||
        freqFormAction ||
        freqBolaVermelha ||
        (freqSelectPeriodo && getTexto().indexOf('frequência') !== -1) ||
        getTexto().indexOf('frequência detalhada do discente') !== -1) {
        return 'frequencia_detalhada';
    }

    // 5. Relatórios (Matrícula e Notas)
    if (document.getElementById('relatorio-paisagem-container') ||
        document.getElementById('relatorio') ||
        document.querySelector('.tabelaRelatorio') ||
        document.getElementById('matriculas') ||
        document.getElementById('horario')) {
        var txtRel = getTexto();
        if (document.getElementById('matriculas') ||
            document.getElementById('horario') ||
            txtRel.indexOf('comprovante de matrícula') !== -1 ||
            txtRel.indexOf('atestado de matrícula') !== -1) {
            return 'matricula';
        }
        return 'notas';
    }

    // 6. Login
    if (document.forms['loginForm'] ||
        urlAtual.indexOf('public/home.jsf') !== -1 ||
        urlAtual.indexOf('modo=classico') !== -1 ||
        getHtml().indexOf('vertelalogin.do') !== -1) {
        return 'login';
    }

    // 7. Fórum
    if (document.getElementById('forum-portal')) {
        return 'forum';
    }
    if (document.querySelector('input[value*="Postar Mensagem"]')) {
        return 'forum_thread';
    }
    if (document.getElementById('noticias-app-container')) {
        return 'portal_unoticias';
    }

    // 8. Tarefa
    var legendEl = document.querySelector('legend');
    var legendText = legendEl && legendEl.textContent ? legendEl.textContent.toLowerCase() : '';
    if (urlAtual.indexOf('enviartarefa.jsf') !== -1 ||
        document.querySelector('form[action*="enviarTarefa.jsf"]') ||
        document.querySelector('form[action*="TarefaTurma"]') ||
        document.getElementById('j_id_jsp_193772822_266') ||
        legendText.indexOf('responder tarefa') !== -1) {
        return 'tarefa';
    }

    // 9. Declaração de vínculo
    if (urlAtual.indexOf('declaracaovinculo') !== -1 ||
        urlAtual.indexOf('declaracao') !== -1 ||
        getTexto().indexOf('declaração de vínculo') !== -1 ||
        getTexto().indexOf('declaração de matricula') !== -1) {
        return 'declaracao_vinculo';
    }

    // 10. Turma virtual e participantes
    var pgParticipante = urlAtual.indexOf('participantes.jsf') !== -1 ||
        !!document.querySelector('table.participantes') ||
        !!document.querySelector('form[action*="participantes.jsf"]');

    if (!pgParticipante && (
        document.getElementById('barraEsquerda') ||
        document.getElementById('nomeDaTurma') ||
        document.querySelector('.itemMenuHeaderTurma')
    )) {
        return 'turma_virtual';
    }

    if (pgParticipante) {
        return 'participantes_turma';
    }

    // 11. Erros de servidor
    var titulo = getTitulo();
    var txtErro = getTexto();
    if (titulo.indexOf('502') !== -1 ||
        titulo.indexOf('bad gateway') !== -1 ||
        titulo.indexOf('gateway time-out') !== -1 ||
        txtErro.indexOf('bad gateway') !== -1 ||
        getHtml().indexOf('502 bad gateway') !== -1 ||
        getHtml().indexOf('application is offline') !== -1 ||
        getHtml().indexOf('service temporarily unavailable') !== -1) {
        return 'erro_servidor';
    }

    return 'default';
})();