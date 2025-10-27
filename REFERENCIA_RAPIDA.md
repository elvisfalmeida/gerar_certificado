# 🚀 Guia de Referência Rápida - Certificados SSL

## 📦 Arquivos Disponíveis

```
├── gerar_certificado_ssl.sh       # Gera certificado usando Certbot
├── gerar_certificado_acme.sh      # Gera certificado usando ACME.sh (mais leve)
├── renovar_certificados.sh        # Renova e reconverte certificados
├── verificar_certificados.sh      # Verifica validade dos certificados
├── configurar_renovacao_auto.sh   # Configura renovação automática
└── README_CERTIFICADOS.md         # Documentação completa
```

## ⚡ Uso Rápido

### 1. Gerar Certificado (Escolha um método)

**Método 1: Certbot (Recomendado para produção)**
```bash
sudo ./gerar_certificado_ssl.sh meusite.com.br contato@meusite.com.br
```

**Método 2: ACME.sh (Mais rápido e leve)**
```bash
./gerar_certificado_acme.sh meusite.com.br contato@meusite.com.br
```

**Método 3: Certificado Wildcard (*.dominio.com)**
```bash
./gerar_certificado_acme.sh meusite.com.br contato@meusite.com.br --wildcard
```

### 2. Processo de Validação DNS

Quando o script pedir, adicione no seu DNS:

```
Tipo: TXT
Nome: _acme-challenge.meusite.com.br
Valor: [código fornecido pelo script]
TTL: 300
```

**Verificar se o registro está ativo:**
```bash
# Linux/Mac
dig _acme-challenge.meusite.com.br TXT

# Ou use: https://dnschecker.org
```

Aguarde 5-15 minutos e pressione ENTER no script.

### 3. Arquivos Gerados

```
~/certificados/meusite.com.br/
├── fullchain.pem           # Use este no Nginx/Apache
├── privkey.pem            # Chave privada
├── cert.pem               # Certificado apenas
├── chain.pem              # Chain intermediário
└── meusite.com.br.pfx     # Para Windows/IIS (senha: 123456)
```

### 4. Verificar Validade

```bash
./verificar_certificados.sh
```

### 5. Renovar Certificados

```bash
./renovar_certificados.sh
```

### 6. Configurar Renovação Automática

```bash
./configurar_renovacao_auto.sh
```

## 🔧 Exemplos de Configuração

### Nginx

```nginx
server {
    listen 443 ssl http2;
    server_name meusite.com.br www.meusite.com.br;

    ssl_certificate /home/usuario/certificados/meusite.com.br/fullchain.pem;
    ssl_certificate_key /home/usuario/certificados/meusite.com.br/privkey.pem;
    
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;
    
    location / {
        root /var/www/html;
        index index.html;
    }
}
```

**Aplicar configuração:**
```bash
sudo nginx -t
sudo systemctl reload nginx
```

### Apache

```apache
<VirtualHost *:443>
    ServerName meusite.com.br
    ServerAlias www.meusite.com.br
    
    DocumentRoot /var/www/html
    
    SSLEngine on
    SSLCertificateFile /home/usuario/certificados/meusite.com.br/cert.pem
    SSLCertificateKeyFile /home/usuario/certificados/meusite.com.br/privkey.pem
    SSLCertificateChainFile /home/usuario/certificados/meusite.com.br/chain.pem
    
    SSLProtocol all -SSLv3 -TLSv1 -TLSv1.1
    SSLCipherSuite HIGH:!aNULL:!MD5
</VirtualHost>
```

**Aplicar configuração:**
```bash
sudo a2enmod ssl
sudo apachectl configtest
sudo systemctl reload apache2
```

### Docker

```yaml
version: '3'
services:
  web:
    image: nginx
    volumes:
      - /home/usuario/certificados/meusite.com.br:/etc/nginx/certs:ro
    ports:
      - "443:443"
```

### Node.js Express

```javascript
const https = require('https');
const fs = require('fs');
const express = require('express');

const app = express();

const options = {
  key: fs.readFileSync('/home/usuario/certificados/meusite.com.br/privkey.pem'),
  cert: fs.readFileSync('/home/usuario/certificados/meusite.com.br/fullchain.pem')
};

https.createServer(options, app).listen(443, () => {
  console.log('HTTPS Server running on port 443');
});
```

### Python Flask

```python
from flask import Flask
app = Flask(__name__)

if __name__ == '__main__':
    app.run(
        ssl_context=(
            '/home/usuario/certificados/meusite.com.br/fullchain.pem',
            '/home/usuario/certificados/meusite.com.br/privkey.pem'
        ),
        host='0.0.0.0',
        port=443
    )
```

## 🔐 Alterar Senha do PFX

Para usar senha diferente, edite o script ou gere manualmente:

```bash
openssl pkcs12 -export \
    -out meusite.pfx \
    -inkey privkey.pem \
    -in fullchain.pem \
    -password pass:MinhaSenh@Forte123
```

## 📊 Comandos Úteis

### Verificar certificado
```bash
openssl x509 -in cert.pem -text -noout
```

### Ver data de expiração
```bash
openssl x509 -in cert.pem -noout -dates
```

### Testar SSL do site
```bash
openssl s_client -connect meusite.com.br:443 -servername meusite.com.br
```

### Verificar PFX
```bash
openssl pkcs12 -info -in meusite.pfx -password pass:123456
```

### Extrair chave do PFX
```bash
openssl pkcs12 -in meusite.pfx -nocerts -out key.pem -password pass:123456 -nodes
```

### Extrair certificado do PFX
```bash
openssl pkcs12 -in meusite.pfx -clcerts -nokeys -out cert.pem -password pass:123456
```

## 🐛 Solução de Problemas Comuns

### Erro: "DNS record not found"
```bash
# Verificar propagação DNS
dig _acme-challenge.meusite.com.br TXT @8.8.8.8
dig _acme-challenge.meusite.com.br TXT @1.1.1.1

# Espere mais tempo (até 15 minutos em alguns casos)
```

### Erro: "Rate limit exceeded"
Let's Encrypt permite 5 certificados por semana por domínio.
Aguarde uma semana ou use o ambiente de staging para testes.

### Certificado não funcionando no navegador
```bash
# Verificar permissões
chmod 600 ~/certificados/meusite.com.br/privkey.pem

# Verificar se é o fullchain.pem (não o cert.pem)
# No Nginx/Apache, sempre use fullchain.pem
```

### Renovação falhou
```bash
# Verificar logs
tail -f ~/certificados/renovacao.log

# Renovar manualmente
sudo certbot renew --dry-run  # Teste
sudo certbot renew            # Renovação real
```

## ⚙️ Configuração de Cron

### Ver tarefas agendadas
```bash
crontab -l
```

### Editar cron manualmente
```bash
crontab -e
```

### Exemplos de agendamento
```bash
# Todo dia às 2h da manhã
0 2 * * * /path/script.sh

# Toda segunda às 3h
0 3 * * 1 /path/script.sh

# A cada 12 horas
0 */12 * * * /path/script.sh
```

## 📧 Notificações por Email

Instalar mailutils:
```bash
sudo apt-get install mailutils
```

Adicionar ao cron:
```bash
0 8 * * 0 /path/verificar_certificados.sh | mail -s "Verificação SSL" admin@meusite.com.br
```

## 🔒 Segurança

### Permissões corretas
```bash
chmod 600 ~/certificados/*/privkey.pem
chmod 644 ~/certificados/*/fullchain.pem
```

### Backup dos certificados
```bash
tar -czf certificados-backup-$(date +%Y%m%d).tar.gz ~/certificados/
```

### Testar segurança SSL
- https://www.ssllabs.com/ssltest/
- https://www.digicert.com/help/

## 📞 Recursos

- Let's Encrypt: https://letsencrypt.org/
- Certbot: https://certbot.eff.org/
- ACME.sh: https://github.com/acmesh-official/acme.sh
- SSL Labs: https://www.ssllabs.com/ssltest/

## ✅ Checklist Pós-Instalação

- [ ] Certificado gerado com sucesso
- [ ] PFX criado com senha 123456
- [ ] Certificado configurado no servidor web
- [ ] HTTPS funcionando no navegador
- [ ] Renovação automática configurada
- [ ] Backup dos certificados realizado
- [ ] Teste no SSL Labs feito
- [ ] Documentação salva

---

💡 **Dica:** Sempre teste a renovação antes da expiração:
```bash
sudo certbot renew --dry-run
```
