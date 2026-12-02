<#-- Layout dos e-mails do FipID: tabelas e estilos inline (Gmail ignora <style> em varios casos), sem fontes web. -->
<#macro emailLayout titulo resumo="">
<#assign logo = (properties.logoUrl)!"">
<#if !logo?has_content><#assign logo = ((link)!"")?keep_before("/realms/") + "/resources/00000/login/fipid/img/logo.png"></#if>
<#assign fonteTitulo = "'Archivo','Arial Black',Arial,Helvetica,sans-serif">
<#assign fonteTexto = "'Atkinson Hyperlegible Next','Segoe UI',Roboto,Arial,Helvetica,sans-serif">
<!DOCTYPE html>
<html lang="${locale.language}" dir="${(ltr)?then('ltr','rtl')}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light">
<title>${titulo}</title>
</head>
<body style="margin:0;padding:0;background-color:#F2F5FB;">
<div style="display:none;max-height:0;overflow:hidden;opacity:0;color:#F2F5FB;">${resumo}</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color:#F2F5FB;">
<tr><td align="center" style="padding:24px 12px;">
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:600px;background-color:#FFFFFF;border:1px solid #DCE2EF;border-radius:20px;">
    <tr><td style="border-radius:20px 20px 0 0;font-size:0;line-height:0;">
      <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0"><tr>
        <td height="8" style="height:8px;background-color:#0033C4;border-radius:20px 0 0 0;font-size:0;line-height:0;">&nbsp;</td>
        <td width="18%" height="8" style="width:18%;height:8px;background-color:#F26B0F;border-radius:0 20px 0 0;font-size:0;line-height:0;">&nbsp;</td>
      </tr></table>
    </td></tr>
    <tr><td style="padding:28px 32px 0 32px;">
      <img src="${logo}" width="150" alt="FipID" style="display:block;width:150px;max-width:150px;height:auto;border:0;font-family:${fonteTitulo};font-size:22px;font-weight:800;color:#0033C4;">
    </td></tr>
    <tr><td style="padding:28px 32px 36px 32px;font-family:${fonteTexto};font-size:16px;line-height:1.5;color:#0B1533;text-align:left;">
      <h1 style="margin:0 0 16px 0;font-family:${fonteTitulo};font-size:26px;line-height:1.2;font-weight:800;color:#0B1533;">${titulo}</h1>
      <#nested>
    </td></tr>
  </table>
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:600px;">
    <tr><td style="padding:16px 32px;font-family:${fonteTexto};font-size:13px;line-height:1.45;color:#4A5470;text-align:left;">${msg("emailRodape")}</td></tr>
  </table>
</td></tr>
</table>
</body>
</html>
</#macro>

<#-- Botao a prova de Outlook/Gmail: o fundo fica na celula, o link ocupa a celula inteira. -->
<#macro botao href texto>
<table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:24px 0;"><tr>
  <td align="center" bgcolor="#0033C4" style="background-color:#0033C4;border-radius:10px;">
    <a href="${href}" target="_blank" style="display:inline-block;padding:14px 28px;min-height:20px;font-family:'Atkinson Hyperlegible Next','Segoe UI',Roboto,Arial,Helvetica,sans-serif;font-size:16px;line-height:20px;font-weight:700;color:#FFFFFF;text-decoration:none;border-radius:10px;">${texto}</a>
  </td>
</tr></table>
</#macro>

<#-- Parte comum do corpo: botao, validade, link de reserva e aviso "nao foi voce". -->
<#macro corpo href textoBotao>
<@botao href textoBotao />
<p style="margin:0 0 16px 0;">${msg("emailValidade", linkExpirationFormatter(linkExpiration))}</p>
<p style="margin:0 0 16px 0;font-size:13px;line-height:1.45;color:#4A5470;">${msg("emailLinkReserva")}<br><a href="${href}" style="color:#0033C4;word-break:break-all;">${href}</a></p>
<p style="margin:24px 0 0 0;padding-top:16px;border-top:1px solid #DCE2EF;font-size:14px;line-height:1.45;color:#4A5470;">${msg("emailIgnore")}</p>
</#macro>
