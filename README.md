# Guia de Geração de Certificados SSL com Desafio DNS

Este guia contém scripts para gerar certificados SSL Let's Encrypt usando validação DNS manual e converter para formato PFX.

## 📋 Pré-requisitos

- Sistema Linux (Ubuntu, Debian, CentOS, etc.)
- Acesso root ou sudo
- Acesso ao painel DNS do seu domínio
- OpenSSL instalado

## 🚀 Scripts Disponíveis

### 1. **gerar_certificado_ssl.sh** (Certbot)
Usa o Certbot oficial do Let's Encrypt. Mais robusto e amplamente suportado.

### 2. **gerar_certificado_acme.sh** (ACME.sh)
Usa acme.sh, alternativa mais leve e fácil de instalar.

## 📝 Como Usar

### Opção 1: Usando Certbot (Recomendado para produção)

```bash
# Tornar o script executável
chmod +x gerar_certificado_ssl.sh

# Gerar certificado para um domínio
sudo ./gerar_certificado_ssl.sh seudominio.com.br seu@email.com
```

### Opção 2: Usando ACME.sh (Mais leve)

```bash
# Tornar o script executável
chmod +x gerar_certificado_acme.sh

# Gerar certificado simples
./gerar_certificado_acme.sh seudominio.com.br seu@email.com

# Gerar certificado wildcard (*.seudominio.com.br)
./gerar_certificado_acme.sh seudominio.com.br seu@email.com --wildcard
```

## 🔐 Processo de Validação DNS

Quando você executar o script, ele irá:

1. **Solicitar a criação de um registro TXT no DNS**
   
   O script mostrará algo como:
   ```
   Please deploy a DNS TXT record under the name
   _acme-challenge.seudominio.com.br with the following value:

   xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx

   Before continuing, verify the record is deployed.
   ```

2. **Adicionar o registro no seu DNS**

   No seu painel de DNS (GoDaddy, Cloudflare, Route53, etc.), adicione:
   
   - **Tipo:** TXT
   - **Nome/Host:** `_acme-challenge` ou `_acme-challenge.seudominio.com.br`
   - **Valor:** O código fornecido pelo script
   - **TTL:** 300 (5 minutos) ou menor

3. **Aguardar a propagação DNS (importante!)**

   Antes de continuar, verifique se o registro está ativo:
   ```bash
   # Linux/Mac
   dig _acme-challenge.seudominio.com.br TXT
   
   # Ou use ferramentas online
   # https://dnschecker.org
   ```

4. **Continuar o script**
   
   Após confirmar que o registro está ativo, pressione ENTER no script.

## 📦 Arquivos Gerados

Os certificados serão salvos em: `~/certificados/seudominio.com.br/`

```
certificados/seudominio.com.br/
├── cert.pem         # Certificado do domínio
├── privkey.pem      # Chave privada
├── fullchain.pem    # Certificado + Chain (use este no nginx/apache)
├── chain.pem        # Chain intermediário
└── seudominio.com.br.pfx  # Formato PFX/PKCS12 (senha: 123456)
```

## 🔄 Renovação de Certificados

Os certificados Let's Encrypt são válidos por **90 dias**.

### Renovar com Certbot:
```bash
sudo certbot renew
```

### Renovar com ACME.sh:
```bash
~/.acme.sh/acme.sh --renew -d seudominio.com.br --yes-I-know-dns-manual-mode-enough-go-ahead-please
```

**Importante:** Na renovação manual, você precisará criar um NOVO registro TXT no DNS.

## 💡 Exemplos de Uso dos Certificados

### Nginx
```nginx
server {
    listen 443 ssl;
    server_name seudominio.com.br;

    ssl_certificate /home/usuario/certificados/seudominio.com.br/fullchain.pem;
    ssl_certificate_key /home/usuario/certificados/seudominio.com.br/privkey.pem;
    
    # ... resto da configuração
}
```

### Apache
```apache
<VirtualHost *:443>
    ServerName seudominio.com.br
    
    SSLEngine on
    SSLCertificateFile /home/usuario/certificados/seudominio.com.br/cert.pem
    SSLCertificateKeyFile /home/usuario/certificados/seudominio.com.br/privkey.pem
    SSLCertificateChainFile /home/usuario/certificados/seudominio.com.br/chain.pem
    
    # ... resto da configuração
</VirtualHost>
```

### Windows IIS (usando PFX)
1. Abra o IIS Manager
2. Vá em "Server Certificates"
3. Clique em "Import"
4. Selecione o arquivo `.pfx`
5. Digite a senha: `123456`
6. Clique em "OK"

### Docker/Aplicações
```bash
# Usar fullchain.pem e privkey.pem
docker run -v /home/usuario/certificados/seudominio.com.br:/certs app
```

## 🛠️ Solução de Problemas

### Erro: "certbot: command not found"
```bash
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install certbot

# CentOS/RHEL
sudo yum install certbot
```

### Erro: "DNS record not found"
- Aguarde mais tempo (pode levar até 15 minutos)
- Verifique se o registro TXT está correto
- Use `dig` ou `nslookup` para verificar

### Erro ao gerar PFX
```bash
# Instalar OpenSSL
sudo apt-get install openssl  # Ubuntu/Debian
sudo yum install openssl      # CentOS/RHEL
```

## ⚠️ Avisos Importantes

1. **Segurança do PFX:** A senha padrão é `123456`. Para produção, considere usar uma senha mais forte.

2. **Limite de requisições:** Let's Encrypt tem limite de 5 certificados por semana por domínio. Não faça muitos testes!

3. **Backup:** Sempre faça backup dos seus certificados e chaves privadas.

4. **Permissões:** Os arquivos de chave privada devem ter permissões restritas:
   ```bash
   chmod 600 ~/certificados/seudominio.com.br/privkey.pem
   ```

5. **Renovação automática:** Para produção, configure renovação automática via cron.

## 📚 Recursos Adicionais

- [Let's Encrypt](https://letsencrypt.org/)
- [Certbot Documentation](https://certbot.eff.org/)
- [ACME.sh GitHub](https://github.com/acmesh-official/acme.sh)
- [DNS Checker](https://dnschecker.org/)

## 🔐 Alterando a Senha do PFX

Se você quiser usar uma senha diferente de `123456`, edite a linha no script:

```bash
PFX_PASSWORD="sua_senha_aqui"
```

Ou gere manualmente:
```bash
openssl pkcs12 -export \
    -out certificado.pfx \
    -inkey privkey.pem \
    -in fullchain.pem \
    -password pass:SuaSenhaForte
```

## 📞 Suporte

Se tiver problemas:
1. Verifique os logs do script
2. Confirme que o registro DNS está propagado
3. Verifique se há limites de taxa do Let's Encrypt
4. Consulte a documentação oficial do Certbot/ACME.sh
