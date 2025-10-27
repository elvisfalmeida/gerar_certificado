#!/bin/bash

# Script para gerar certificado SSL com desafio DNS e converter para PFX
# Uso: ./gerar_certificado_ssl.sh dominio.com email@example.com

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Função para exibir mensagens
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCESSO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[AVISO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERRO]${NC} $1"
}

# Verificar parâmetros
if [ "$#" -lt 2 ]; then
    print_error "Uso: $0 <dominio> <email>"
    echo "Exemplo: $0 exemplo.com.br admin@exemplo.com.br"
    exit 1
fi

DOMAIN=$1
EMAIL=$2
CERT_DIR="/etc/letsencrypt/live/$DOMAIN"
OUTPUT_DIR="$HOME/certificados/$DOMAIN"
PFX_PASSWORD="123456"

print_info "=== Gerador de Certificado SSL com Desafio DNS ==="
echo ""
print_info "Domínio: $DOMAIN"
print_info "Email: $EMAIL"
echo ""

# Verificar se certbot está instalado
if ! command -v certbot &> /dev/null; then
    print_warning "Certbot não encontrado. Tentando instalar..."
    
    if command -v apt-get &> /dev/null; then
        sudo apt-get update
        sudo apt-get install -y certbot
    elif command -v yum &> /dev/null; then
        sudo yum install -y certbot
    else
        print_error "Não foi possível instalar o certbot automaticamente."
        print_info "Instale manualmente: https://certbot.eff.org/"
        exit 1
    fi
fi

# Verificar se openssl está instalado
if ! command -v openssl &> /dev/null; then
    print_error "OpenSSL não encontrado. Instale o OpenSSL primeiro."
    exit 1
fi

# Criar diretório de saída
mkdir -p "$OUTPUT_DIR"

print_info "Iniciando processo de geração do certificado..."
echo ""
print_warning "IMPORTANTE: Você precisará criar um registro TXT no seu DNS!"
echo ""

# Gerar certificado usando desafio DNS manual
print_info "Executando certbot..."
echo ""

sudo certbot certonly \
    --manual \
    --preferred-challenges dns \
    --email "$EMAIL" \
    --agree-tos \
    --no-eff-email \
    --manual-public-ip-logging-ok \
    -d "$DOMAIN" \
    -d "*.$DOMAIN"

# Verificar se o certificado foi gerado
if [ ! -d "$CERT_DIR" ]; then
    print_error "Certificado não foi gerado. Verifique os logs acima."
    exit 1
fi

print_success "Certificado gerado com sucesso!"
echo ""

# Copiar certificados para o diretório de saída
print_info "Copiando certificados para: $OUTPUT_DIR"
sudo cp "$CERT_DIR/fullchain.pem" "$OUTPUT_DIR/"
sudo cp "$CERT_DIR/privkey.pem" "$OUTPUT_DIR/"
sudo cp "$CERT_DIR/cert.pem" "$OUTPUT_DIR/"
sudo cp "$CERT_DIR/chain.pem" "$OUTPUT_DIR/"

# Ajustar permissões
sudo chown -R $USER:$USER "$OUTPUT_DIR"
chmod 600 "$OUTPUT_DIR"/*.pem

print_success "Certificados copiados!"
echo ""

# Gerar arquivo PFX
print_info "Gerando arquivo PFX..."
openssl pkcs12 -export \
    -out "$OUTPUT_DIR/$DOMAIN.pfx" \
    -inkey "$OUTPUT_DIR/privkey.pem" \
    -in "$OUTPUT_DIR/fullchain.pem" \
    -password pass:$PFX_PASSWORD

if [ $? -eq 0 ]; then
    print_success "Arquivo PFX gerado com sucesso!"
    echo ""
    print_info "=== RESUMO DOS ARQUIVOS GERADOS ==="
    echo ""
    echo "📁 Diretório: $OUTPUT_DIR"
    echo ""
    echo "Certificados PEM:"
    echo "  • fullchain.pem  - Certificado completo (com chain)"
    echo "  • privkey.pem    - Chave privada"
    echo "  • cert.pem       - Certificado apenas"
    echo "  • chain.pem      - Chain intermediário"
    echo ""
    echo "Certificado PFX:"
    echo "  • $DOMAIN.pfx"
    echo "  • Senha do PFX: $PFX_PASSWORD"
    echo ""
    print_info "=== INFORMAÇÕES DO CERTIFICADO ==="
    echo ""
    openssl x509 -in "$OUTPUT_DIR/cert.pem" -noout -subject -issuer -dates
    echo ""
    print_success "Processo concluído com sucesso!"
    echo ""
    print_warning "LEMBRETE: O certificado expira em 90 dias. Configure a renovação automática!"
else
    print_error "Erro ao gerar arquivo PFX."
    exit 1
fi

# Exibir localização dos arquivos
print_info "Todos os arquivos estão em: $OUTPUT_DIR"
echo ""
