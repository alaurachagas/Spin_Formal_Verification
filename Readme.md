# Sobre o repositório

Modelo e verificação formal (Model Checking) de um sistema de controle de elevadores implementado em PROMELA utilizando a ferramenta Spin. O sistema coordena múltiplos elevadores usando o algoritmo SCAN com escalonamento em turnos (Round Robin) e limita as chamadas simultâneas para evitar a explosão de estados. O projeto valida propriedades em LTL para garantir que o sistema opere sem deadlocks e atenda a todos os pedidos.

# Pré-requesitos

- WSL (para usuários de Windows)
- Spin Model Checking e bibliotecas necessárias
- iSpin (opcional)

## Guia de instalação dos pré-requesitos

1. WSL

Em um terminal do PowerShell, instale o WSL com o seguinte comando:

```sh
wsl --install -d Ubuntu
```

Espere a instalação e rode ambos os comandos abaixo para definir o WSL Ubuntu como o *default* e iniciar ambiente virtual:

```sh
wsl -s Ubuntu
wsl
```

2. Spin e dependencias

Dentro do ambiente WSL, instale as seguintes dependencias:

```sh
sudo apt update
sudo apt install gcc tk tcl
```

E por fim, instale o Spin:

```sh
sudo apt install spin
```

3. iSpin

Por fim, para ter acesso à interface gráfica execute o seguinte comando no terminal:

```sh
wget https://raw.githubusercontent.com/nimble-code/Spin/master/optional_gui/ispin.tcl
```

Esse comando irá baixar o arquivo **ispin.tcl** e para abri-lo, execute o seguinte comando:

```sh
wish ispin.tcl
```

# Como usar o repositório

Para usar esse repositório, primeiro, crie uma cópia local usando o seguinte comando:

```sh
git clone https://github.com/alaurachagas/Spin_Formal_Verification.git
cd Spin_Formal_Verification
```

Dentro do ambiente Ubuntu inicie o iSpin com o modelo do sistema:

```sh
wish \<PATH_TO_FILE>\ispin.tcl Elevador.pml
```

Para verificar as propriedades do sistema, abra a aba de *Verification* e escolha uma das 4 verificações disponíveis selecionando a opção *use claim* e escrevendo na caixa de texto do *claim name (opt)*.