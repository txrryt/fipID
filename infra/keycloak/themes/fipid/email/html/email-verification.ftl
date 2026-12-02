<#import "template.ftl" as layout>
<@layout.emailLayout titulo=msg("emailVerificationTitulo") resumo=msg("emailVerificationResumo")>
<p style="margin:0 0 8px 0;">${msg("emailVerificationTexto")}</p>
<@layout.corpo href=link textoBotao=msg("emailVerificationBotao") />
</@layout.emailLayout>
