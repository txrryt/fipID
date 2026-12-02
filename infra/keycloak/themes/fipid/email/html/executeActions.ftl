<#import "template.ftl" as layout>
<@layout.emailLayout titulo=msg("executeActionsTitulo") resumo=msg("executeActionsResumo")>
<p style="margin:0 0 8px 0;">${msg("executeActionsTexto")}</p>
<@layout.corpo href=link textoBotao=msg("executeActionsBotao") />
</@layout.emailLayout>
