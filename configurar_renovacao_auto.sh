#!/bin/bash

# Script para configurar renovação automática de certificados via cron

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCESSO]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[AVISO]${NC} $1"; }
print_error() { echo -e "${RED}[ERRO]${NC} $1"; }

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

print_info "=== Configurador de Renovação Automática ==="
echo ""

# Verificar se cron está instalado
if ! command -v crontab &> /dev/null; then
    print_error "Cron não está instalado!"
    echo ""
    print_info "Instale com:"
    echo "  Ubuntu/Debian: sudo apt-get install cron"
    echo "  CentOS/RHEL: sudo yum install cronie"
    exit 1
fi

print_info "Escolha o método de renovação:"
echo ""
echo "1) Certbot (recomendado para instalação via apt/yum)"
echo "2) ACME.sh (recomendado para instalação via script)"
echo "3) Apenas verificação de expiração (sem renovação automática)"
echo "4) Remover configuração de cron"
echo ""
read -p "Opção: " opcao

case $opcao in
    1)
        # Certbot
        print_info "Configurando renovação automática com Certbot..."
        
        # Criar script de renovação
        cat > "$SCRIPT_DIR/renovacao_automatica.sh" << 'EOF'
#!/bin/bash
# Script de renovação automática - Certbot

LOG_FILE="$HOME/certificados/renovacao.log"
PFX_PASSWORD="123456"

echo "=== Renovação Automática - $(date) ===" >> "$LOG_FILE"

# Renovar certificados
certbot renew >> "$LOG_FILE" 2>&1

# Converter para PFX
for cert_dir in /etc/letsencrypt/live/*/; do
    if [ -d "$cert_dir" ]; then
        domain=$(basename "$cert_dir")
        if [ "$domain" != "README" ]; then
            output_dir="$HOME/certificados/$domain"
            mkdir -p "$output_dir"
            
            if [ -f "$cert_dir/fullchain.pem" ]; then
                cp "$cert_dir/fullchain.pem" "$output_dir/"
                cp "$cert_dir/privkey.pem" "$output_dir/"
                
                openssl pkcs12 -export \
                    -out "$output_dir/$domain.pfx" \
                    -inkey "$output_dir/privkey.pem" \
                    -in "$output_dir/fullchain.pem" \
                    -password pass:$PFX_PASSWORD >> "$LOG_FILE" 2>&1
                
                echo "PFX gerado para $domain" >> "$LOG_FILE"
            fi
        fi
    fi
done

echo "Renovação concluída - $(date)" >> "$LOG_FILE"
echo "" >> "$LOG_FILE"
EOF
        
        chmod +x "$SCRIPT_DIR/renovacao_automatica.sh"
        
        # Adicionar ao cron (executa toda segunda-feira às 3h da manhã)
        (crontab -l 2>/dev/null | grep -v "renovacao_automatica.sh"; echo "0 3 * * 1 $SCRIPT_DIR/renovacao_automatica.sh") | crontab -
        
        print_success "Renovação automática configurada!"
        print_info "Os certificados serão verificados toda segunda-feira às 3h da manhã"
        ;;
        
    2)
        # ACME.sh
        print_info "Configurando renovação automática com ACME.sh..."
        
        ACME_HOME="$HOME/.acme.sh"
        
        if [ ! -d "$ACME_HOME" ]; then
            print_error "ACME.sh não está instalado!"
            exit 1
        fi
        
        # ACME.sh já configura renovação automática por padrão
        print_info "ACME.sh já possui renovação automática configurada por padrão."
        print_info "Verificando configuração..."
        
        if crontab -l 2>/dev/null | grep -q "acme.sh"; then
            print_success "Cron do ACME.sh encontrado!"
            echo ""
            echo "Configuração atual:"
            crontab -l | grep "acme.sh"
        else
            print_warning "Cron do ACME.sh não encontrado. Instalando..."
            "$ACME_HOME/acme.sh" --install-cronjob
        fi
        
        # Criar script para reconverter PFX após renovação
        cat > "$SCRIPT_DIR/reconverter_pfx.sh" << 'EOF'
#!/bin/bash
# Reconverte certificados ACME.sh para PFX após renovação

PFX_PASSWORD="123456"
ACME_HOME="$HOME/.acme.sh"
LOG_FILE="$HOME/certificados/reconversao.log"

echo "=== Reconversão PFX - $(date) ===" >> "$LOG_FILE"

for cert_dir in "$ACME_HOME"/*/; do
    if [ -d "$cert_dir" ]; then
        domain=$(basename "$cert_dir")
        if [ -f "$cert_dir/fullchain.pem" ]; then
            output_dir="$HOME/certificados/$domain"
            mkdir -p "$output_dir"
            
            cp "$cert_dir/fullchain.pem" "$output_dir/"
            cp "$cert_dir/privkey.pem" "$output_dir/"
            
            openssl pkcs12 -export \
                -out "$output_dir/$domain.pfx" \
                -inkey "$output_dir/privkey.pem" \
                -in "$output_dir/fullchain.pem" \
                -password pass:$PFX_PASSWORD >> "$LOG_FILE" 2>&1
            
            echo "PFX reconvertido para $domain" >> "$LOG_FILE"
        fi
    fi
done

echo "Reconversão concluída - $(date)" >> "$LOG_FILE"
echo "" >> "$LOG_FILE"
EOF
        
        chmod +x "$SCRIPT_DIR/reconverter_pfx.sh"
        
        # Adicionar ao cron para reconverter PFX após renovação (terça-feira 4h)
        (crontab -l 2>/dev/null | grep -v "reconverter_pfx.sh"; echo "0 4 * * 2 $SCRIPT_DIR/reconverter_pfx.sh") | crontab -
        
        print_success "Script de reconversão PFX configurado!"
        ;;
        
    3)
        # Apenas verificação
        print_info "Configurando verificação de expiração..."
        
        # Adicionar verificação semanal (domingo às 8h)
        (crontab -l 2>/dev/null | grep -v "verificar_certificados.sh"; echo "0 8 * * 0 $SCRIPT_DIR/verificar_certificados.sh | mail -s 'Verificação de Certificados' seu@email.com") | crontab -
        
        print_success "Verificação semanal configurada!"
        print_warning "Não esqueça de substituir 'seu@email.com' no crontab se quiser receber emails"
        ;;
        
    4)
        # Remover
        print_info "Removendo configurações de cron..."
        crontab -l 2>/dev/null | grep -v "renovacao_automatica.sh" | grep -v "reconverter_pfx.sh" | grep -v "verificar_certificados.sh" | crontab -
        print_success "Configurações removidas!"
        ;;
        
    *)
        print_error "Opção inválida!"
        exit 1
        ;;
esac

echo ""
print_info "=== Configuração do Cron Atual ==="
echo ""
crontab -l 2>/dev/null || echo "Nenhuma tarefa configurada"
echo ""
print_info "Para editar manualmente: crontab -e"
print_info "Para ver logs de renovação: cat ~/certificados/renovacao.log"
echo ""
print_success "Configuração concluída!"
