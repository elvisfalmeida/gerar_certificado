#!/bin/bash

# Script para renovar certificados e reconverter para PFX
# Útil para renovações automáticas via cron

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCESSO]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[AVISO]${NC} $1"; }
print_error() { echo -e "${RED}[ERRO]${NC} $1"; }

PFX_PASSWORD="123456"

print_info "=== Script de Renovação e Conversão PFX ==="
echo ""

# Função para converter certificados existentes para PFX
converter_para_pfx() {
    local DOMAIN=$1
    local CERT_PATH=$2
    local OUTPUT_DIR="$HOME/certificados/$DOMAIN"
    
    print_info "Convertendo certificados de $DOMAIN para PFX..."
    
    # Criar diretório se não existir
    mkdir -p "$OUTPUT_DIR"
    
    # Copiar certificados
    if [ -f "$CERT_PATH/fullchain.pem" ] && [ -f "$CERT_PATH/privkey.pem" ]; then
        cp "$CERT_PATH/fullchain.pem" "$OUTPUT_DIR/"
        cp "$CERT_PATH/privkey.pem" "$OUTPUT_DIR/"
        cp "$CERT_PATH/cert.pem" "$OUTPUT_DIR/" 2>/dev/null || true
        cp "$CERT_PATH/chain.pem" "$OUTPUT_DIR/" 2>/dev/null || true
        
        # Gerar PFX
        openssl pkcs12 -export \
            -out "$OUTPUT_DIR/$DOMAIN.pfx" \
            -inkey "$OUTPUT_DIR/privkey.pem" \
            -in "$OUTPUT_DIR/fullchain.pem" \
            -password pass:$PFX_PASSWORD
        
        print_success "PFX gerado em: $OUTPUT_DIR/$DOMAIN.pfx"
        print_info "Senha: $PFX_PASSWORD"
    else
        print_error "Certificados não encontrados em $CERT_PATH"
        return 1
    fi
}

# Função para renovar com Certbot
renovar_certbot() {
    print_info "Verificando certificados Certbot..."
    
    if ! command -v certbot &> /dev/null; then
        print_error "Certbot não está instalado."
        return 1
    fi
    
    # Listar certificados
    print_info "Certificados instalados:"
    sudo certbot certificates
    echo ""
    
    read -p "Deseja renovar os certificados? (s/n): " resposta
    if [ "$resposta" = "s" ] || [ "$resposta" = "S" ]; then
        print_info "Renovando certificados..."
        sudo certbot renew
        
        # Processar cada certificado renovado
        for cert_dir in /etc/letsencrypt/live/*/; do
            if [ -d "$cert_dir" ]; then
                domain=$(basename "$cert_dir")
                if [ "$domain" != "README" ]; then
                    print_info "Processando $domain..."
                    converter_para_pfx "$domain" "$cert_dir"
                fi
            fi
        done
        
        print_success "Renovação concluída!"
    fi
}

# Função para renovar com ACME.sh
renovar_acme() {
    print_info "Verificando certificados ACME.sh..."
    
    ACME_HOME="$HOME/.acme.sh"
    
    if [ ! -d "$ACME_HOME" ]; then
        print_error "ACME.sh não está instalado."
        return 1
    fi
    
    # Listar certificados
    print_info "Certificados instalados:"
    "$ACME_HOME/acme.sh" --list
    echo ""
    
    read -p "Digite o domínio para renovar (ou 'todos' para renovar todos): " domain
    
    if [ "$domain" = "todos" ]; then
        print_info "Renovando todos os certificados..."
        "$ACME_HOME/acme.sh" --renew-all --yes-I-know-dns-manual-mode-enough-go-ahead-please
    else
        print_info "Renovando $domain..."
        "$ACME_HOME/acme.sh" --renew -d "$domain" --yes-I-know-dns-manual-mode-enough-go-ahead-please
        
        # Converter para PFX
        cert_dir="$ACME_HOME/$domain"
        if [ -d "$cert_dir" ]; then
            converter_para_pfx "$domain" "$cert_dir"
        fi
    fi
    
    print_success "Renovação concluída!"
}

# Menu principal
echo "Escolha uma opção:"
echo "1) Renovar certificados Certbot"
echo "2) Renovar certificados ACME.sh"
echo "3) Converter certificados existentes para PFX"
echo "4) Sair"
echo ""
read -p "Opção: " opcao

case $opcao in
    1)
        renovar_certbot
        ;;
    2)
        renovar_acme
        ;;
    3)
        read -p "Digite o domínio: " domain
        read -p "Digite o caminho dos certificados PEM: " cert_path
        converter_para_pfx "$domain" "$cert_path"
        ;;
    4)
        print_info "Saindo..."
        exit 0
        ;;
    *)
        print_error "Opção inválida!"
        exit 1
        ;;
esac

echo ""
print_info "Script finalizado!"
