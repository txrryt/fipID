<#import "template.ftl" as layout>
<@layout.emailLayout titulo=msg("passwordResetTitulo") resumo=msg("passwordResetResumo")>
<p style="margin:0 0 8px 0;">${msg("passwordResetTexto")}</p>
<@layout.corpo href=link textoBotao=msg("passwordResetBotao") />
</@layout.emailLayout>
