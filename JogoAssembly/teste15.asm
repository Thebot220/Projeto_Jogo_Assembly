.386
.model flat, stdcall
.stack 4096
OPTION LJMP

; Funções nativas do Windows (Win32 API)
ExitProcess PROTO, dwExitCode:DWORD
GetStdHandle PROTO, nStdHandle:DWORD
WriteConsoleA PROTO, hConsoleOutput:DWORD, lpBuffer:PTR BYTE, nNumberOfCharsToWrite:DWORD, lpNumberOfCharsWritten:PTR DWORD, lpReserved:PTR DWORD
Sleep PROTO, dwMilliseconds:DWORD
GetAsyncKeyState PROTO, vKey:DWORD
SetConsoleCursorPosition PROTO, hConsoleOutput:DWORD, dwCursorPosition:DWORD
CreateFileA PROTO, lpFileName:PTR BYTE, dwDesiredAccess:DWORD, dwShareMode:DWORD, lpSecurityAttributes:PTR DWORD, dwCreationDisposition:DWORD, dwFlagsAndAttributes:DWORD, hTemplateFile:DWORD
ReadFile PROTO, hFile:DWORD, lpBuffer:PTR BYTE, nNumberOfBytesToRead:DWORD, lpNumberOfBytesRead:PTR DWORD, lpOverlapped:PTR DWORD
CloseHandle PROTO, hObject:DWORD
ReadConsoleA PROTO, hConsoleInput:DWORD, lpBuffer:PTR BYTE, nNumberOfCharsToRead:DWORD, lpNumberOfCharsRead:PTR DWORD, pInputControl:PTR DWORD
FlushConsoleInputBuffer PROTO, hConsoleInput:DWORD
SetConsoleOutputCP PROTO, wCodePageID:DWORD

.const
	LARGURA_MAPA	EQU 29
	ALTURA_MAPA		EQU 13
	SUPORTE_TERMINAL EQU -11
    SUPORTE_ENTRADA EQU -10
    velocidade EQU -3
    TEMPO_PORTAL_REQ EQU 10

.data

    nomeFase1 db "..\JogoAssembly\fase1.txt", 0
    nomeFase2 db "..\JogoAssembly\fase2.txt", 0
    nomeFase3 db "..\JogoAssembly\fase3.txt", 0
    hArquivo DWORD ?
    bytesLidos DWORD ?

    mapaBuffer db 1024 dup(0)
	mapa db 377 dup(0)
    mapaOriginal db 377 dup(0)

    limparTela db 27, "[2J", 27, "[H", 0

    teclaMenu           db 4 dup(?)
    lidosMenu           DWORD ?

    textoMenu           db "=================================", 13, 10
                        db "'  ---     Theo  Verso   ---    '", 13, 10
                        db "=================================", 13, 10, 13, 10
                        db "  1- Ir para o jogo.", 13, 10
                        db "  2- Conheça os amigos do Theo!", 13, 10
                        db "  3- Já vai? Tchau!", 13, 10, 13, 10
                        db "  () Escolha o numero desejado:  () ", 0
    tamTextoMenu        EQU $ - textoMenu - 1

    textoIntegrantes    db "=================================", 13, 10
                        db "'  ---    Amigos do Theo    --- '", 13, 10
                        db "=================================", 13, 10, 13, 10
                        db " -- Nome e RA dos alunos que integraram o projeto -- ", 13, 10

                        db "  - Felipe Costa de Souza - 187396 ", 13, 10
                        db "  - Gabriel Moreno Miranda da Silva - 187404", 13, 10
                        db "  - Gabrielly Paes Vitelli - 185609 ", 13, 10
                        db "  - Ricardo Henrique dos Reis Nascimento - 187581", 13, 10
                        db "  - Théo Enrico Costa - 185332  ", 13, 10, 13, 10

                        db " --  Arquitetura e Organização de Computadores 2026  -- ", 13, 10

                        db " --  Prof. Dr. Fábio Algusto Menocci Cappabianco     -- ", 13, 10, 13, 10

                        db "=================================", 13, 10
                        db "' --  Pq chama Theo Verso ?   -- '", 13, 10
                        db "=================================", 13, 10, 13, 10

                        db " Nosso integrante Theo é um amigo muito legal e merece ser prestigiado em vida. kk #TEAMTHEO ", 13, 10, 13, 10


                        db "() Clique no 'Entrar' para voltar ao menu. Tchau! ()", 0
    tamTextoIntegrantes EQU $ - textoIntegrantes - 1

    textoFases          db "=================================", 13, 10
                        db "'  ---   Fase do Theo Verso   ---   '", 13, 10
                        db "'  ---  Você está preparado ? ---   '", 13, 10
                        db "=================================", 13, 10, 13, 10
                        db "  1- Fase 1", 13, 10
                        db "  2- Fase 2", 13, 10
                        db "  3- Fase 3", 13, 10
                        db "  4- Voltar ao menu inicial", 13, 10, 0
    tamTextoFases       EQU $ - textoFases - 1

    promptFase          db 13, 10, "  () Escolha o numero desejado:  () ", 0
    tamPromptFase       EQU $ - promptFase - 1

    vazio db " "
    parede db "#"
    armadilha db "^"
    portal1 db "O"
    portal2 db "0"
    atirador_e db ">" 
    atirador_d db "<"
    atirador_u db "v"
    tiro db "*"
    botao1 db "b"
    porta1 db "B"
    botao2 db "p"
    porta2 db "P"      
    moeda db "$"
    moedasColetadas DWORD 0
    fraseMoedas db "Moedas: "
    moedasStr db "00", 13, 10

    pontuacaoTotal      DWORD 0
    frasePontuacao      db "Theo-Coin: "
    pontuacaoStr        db "000", 13, 10
    avisoVoltarFase     db "4- Voltar ao Menu Fases", 13, 10, 0
    tamAvisoVoltarFase  EQU $ - avisoVoltarFase - 1

    quebra_de_linha db 13, 10

    frases LABEL BYTE
    fraseEscolha db "Escolha o nível que deseja jogar",10
    fraseErro1 db "Essa não tem... escolha outraa!", 10

    hConsole DWORD ?
    bytesEscritos DWORD ?

    hEntrada DWORD ?
    selecaoBuffer db 4 dup(0)
    bytesLidosConsole DWORD ?

    personagem1 db "@"
    personagem1_x DWORD ?
    personagem1_y DWORD ?
    personagem2 db "&"
    personagem2_x DWORD ?
    personagem2_y DWORD ?

    flecha db "+"
    flecha_x DWORD ?
    flecha_y DWORD ?

    escudo db "-"
    escudoe db "["
    escudod db "]"
    hbescudo_x DWORD 0
    hbescudo_y DWORD 0
    estadoEscudo DWORD 0

    habilidadeArco DWORD 0
    habilidadeEscudo DWORD 0
    habilidadeDash DWORD 0

    reset1_x DWORD ?
    reset1_y DWORD ?
    reset2_x DWORD ?
    reset2_y DWORD ?

    linha DWORD ?
    coluna DWORD ?
    velocidadeAtual DWORD ?
    noAR DWORD ?    
    noAR2 DWORD ?

    habilitarCamarao DWORD 0
    camarao db "%"
    camaraoHP DWORD ?
    camarao_x DWORD ?
    camarao_y DWORD ?
    direcaoCamarao DWORD ?
    noARCamarao DWORD ?

    escudoAtivo DWORD 0
    escudoeAtivo DWORD 0
    escudodAtivo DWORD 0
    flechaAtiva DWORD 0

    temPortal1 DWORD 0
    temPortal2 DWORD 0
    tempoPortal1 DWORD 0
    tempoPortal2 DWORD 0

    porta1Aberta DWORD 0
    porta2Aberta DWORD 0

    temAtirador_e DWORD 0           
    atirador_x_e DWORD 0          
    atirador_y_e DWORD 0           
    tiroAtivo_e DWORD 0           
    tiro_x_e DWORD 0           
    tiro_y_e DWORD 0   

    temAtirador_d DWORD 0           
    atirador_x_d DWORD 0          
    atirador_y_d DWORD 0           
    tiroAtivo_d DWORD 0           
    tiro_x_d DWORD 0           
    tiro_y_d DWORD 0

    temAtirador_u DWORD 0           
    atirador_x_u DWORD 0          
    atirador_y_u DWORD 0           
    tiroAtivo_u DWORD 0           
    tiro_x_u DWORD 0           
    tiro_y_u DWORD 0       

.code

    MenuInicial PROC
    LoopMenu:
        invoke WriteConsoleA, hConsole, OFFSET limparTela, 7, OFFSET lidosMenu, 0
        invoke WriteConsoleA, hConsole, OFFSET textoMenu, tamTextoMenu, OFFSET lidosMenu, 0

        invoke FlushConsoleInputBuffer, hEntrada
        invoke ReadConsoleA, hEntrada, OFFSET teclaMenu, 4, OFFSET lidosMenu, 0

        cmp teclaMenu, '1'
        je IniciarJogo

        cmp teclaMenu, '2'
        je TelaIntegrantes

        cmp teclaMenu, '3'
        je SairDoJogo

        jmp LoopMenu

    TelaIntegrantes:
        invoke WriteConsoleA, hConsole, OFFSET limparTela, 7, OFFSET lidosMenu, 0
        invoke WriteConsoleA, hConsole, OFFSET textoIntegrantes, tamTextoIntegrantes, OFFSET lidosMenu, 0
        invoke FlushConsoleInputBuffer, hEntrada
        invoke ReadConsoleA, hEntrada, OFFSET teclaMenu, 4, OFFSET lidosMenu, 0
        jmp LoopMenu

    IniciarJogo:
        invoke WriteConsoleA, hConsole, OFFSET limparTela, 7, OFFSET lidosMenu, 0
        ret

    SairDoJogo:
        invoke ExitProcess, 0

    MenuInicial ENDP

    main PROC
        INVOKE SetConsoleOutputCP, 65001

        INVOKE GetStdHandle, SUPORTE_TERMINAL
        mov hConsole, eax

        INVOKE GetStdHandle, SUPORTE_ENTRADA
        mov hEntrada, eax

        call MenuInicial

        escolha:
        mov temPortal1, 0
        mov temPortal2, 0
        mov tempoPortal1, 0
        mov tempoPortal2, 0
        mov temAtirador_e, 0
        mov tiroAtivo_e, 0
        mov temAtirador_d, 0
        mov tiroAtivo_d, 0
        mov temAtirador_u, 0
        mov tiroAtivo_u, 0
        mov moedasColetadas, 0
        mov porta1Aberta, 0         
        mov porta2Aberta, 0

        INVOKE WriteConsoleA, hConsole, ADDR limparTela, 7, ADDR bytesEscritos, 0
        INVOKE WriteConsoleA, hConsole, ADDR textoFases, tamTextoFases, ADDR bytesEscritos, 0

        mov eax, pontuacaoTotal
        xor edx, edx
        mov ebx, 100
        div ebx
        add al, '0'
        mov pontuacaoStr[0], al
        mov eax, edx
        xor edx, edx
        mov ebx, 10
        div ebx
        add al, '0'
        mov pontuacaoStr[1], al
        add dl, '0'
        mov pontuacaoStr[2], dl
        INVOKE WriteConsoleA, hConsole, ADDR quebra_de_linha, 2, ADDR bytesEscritos, 0
        INVOKE WriteConsoleA, hConsole, ADDR frasePontuacao, 16, ADDR bytesEscritos, 0
        INVOKE WriteConsoleA, hConsole, ADDR promptFase, tamPromptFase, ADDR bytesEscritos, 0

        INVOKE FlushConsoleInputBuffer, hEntrada
        INVOKE ReadConsoleA, hEntrada, ADDR selecaoBuffer, 4, ADDR bytesLidosConsole, 0

        cmp selecaoBuffer, '1'
        je fase1

        cmp selecaoBuffer, '2'
        je fase2

        cmp selecaoBuffer, '3'
        je fase3

        cmp selecaoBuffer, '4'
        je voltarMenuInicial

        INVOKE WriteConsoleA, hConsole, ADDR fraseErro1, SIZEOF fraseErro1, ADDR bytesEscritos, 0
        INVOKE Sleep, 1000
        jmp escolha

        voltarMenuInicial:
            call MenuInicial
            jmp escolha

        fase1:
            mov habilidadeArco, 0
            mov habilidadeEscudo, 0
            mov habilidadeDash, 0
            mov habilitarCamarao, 0

            mov habilidadeArco, 1
            mov habilidadeEscudo, 1
            mov edx, OFFSET nomeFase1
            jmp montarMapa

        fase2:
            mov habilidadeArco, 0
            mov habilidadeEscudo, 0
            mov habilidadeDash, 0
            mov habilitarCamarao, 0
            
            mov habilidadeArco, 1
            mov habilidadeEscudo, 1
            mov habilitarCamarao, 1
            mov camaraoHP, 5

            mov edx, OFFSET nomeFase2
            jmp montarMapa

        fase3:
            mov habilidadeArco, 0
            mov habilidadeEscudo, 0
            mov habilidadeDash, 0
            mov habilitarCamarao, 0

            mov habilidadeArco, 1
            mov habilidadeEscudo, 1
            mov edx, OFFSET nomeFase3

        montarMapa:
            INVOKE CreateFileA, edx, 80000000h, 1, 0, 3, 128, 0
            mov hArquivo, eax

            cmp eax, -1
            je erroArquivo

            INVOKE ReadFile, hArquivo, ADDR mapaBuffer, 512, ADDR bytesLidos, 0
            INVOKE CloseHandle, hArquivo

            mov esi, 0
            mov edi, 0

            lacoParser:
                cmp edi, 377
                jge fimParser

                mov al, byte ptr [mapaBuffer + esi]

                cmp al, 0
                je fimParser

                cmp al, 13
                je pulaCaractere

                cmp al, 10
                je pulaCaractere

                cmp al, '@'
                jne verificaP2Parser
                mov eax, edi
                xor edx, edx
                mov ebx, LARGURA_MAPA
                div ebx
                mov personagem1_y, eax
                mov personagem1_x, edx
                mov reset1_y, eax
                mov reset1_x, edx
                mov al, ' '                         
                jmp salvaTileParser

                verificaP2Parser:
                cmp al, '&'
                jne verificaCamaraoParser
                mov eax, edi
                xor edx, edx
                mov ebx, LARGURA_MAPA
                div ebx
                mov personagem2_y, eax
                mov personagem2_x, edx
                mov reset2_y, eax
                mov reset2_x, edx
                mov al, ' '
                jmp salvaTileParser

                verificaCamaraoParser:
                cmp al, '%'
                jne salvaTileParser
                mov eax, edi
                xor edx, edx
                mov ebx, LARGURA_MAPA
                div ebx
                mov camarao_y, eax
                mov camarao_x, edx
                mov camaraoHP, 3
                mov direcaoCamarao, 0
                mov noARCamarao, 0
                mov al, ' '

                salvaTileParser:
                mov byte ptr [mapa + edi], al
                mov byte ptr [mapaOriginal + edi], al

                cmp al, '>'
                jne verificaAtiradord
                mov temAtirador_e, 1
                mov eax, edi
                xor edx, edx
                mov ebx, LARGURA_MAPA
                div ebx                    
                mov atirador_y_e, eax
                mov atirador_x_e, edx

                verificaAtiradord:
                cmp al, '<'
                jne verificaAtiradoru
                mov temAtirador_d, 1
                mov eax, edi
                xor edx, edx
                mov ebx, LARGURA_MAPA
                div ebx                    
                mov atirador_y_d, eax
                mov atirador_x_d, edx

                verificaAtiradoru:
                cmp al, 'v'
                jne checaPortaisParser
                mov temAtirador_u, 1
                mov eax, edi
                xor edx, edx
                mov ebx, LARGURA_MAPA
                div ebx                    
                mov atirador_y_u, eax
                mov atirador_x_u, edx

                checaPortaisParser:
                    inc edi

                    cmp al, 'O'
                    jne checaP2NoMapa
                    mov temPortal1, 1

                    checaP2NoMapa:
                    cmp al, '0'
                    jne pulaCaractere
                    mov temPortal2, 1

                pulaCaractere:
                    inc esi
                    jmp lacoParser

                fimParser:
                    jmp iniciaJogo

        erroArquivo: 
            INVOKE ExitProcess, 1

        iniciaJogo:
        INVOKE WriteConsoleA, hConsole, ADDR limparTela, 7, ADDR bytesEscritos, 0

        INVOKE GetStdHandle, SUPORTE_TERMINAL
        mov hConsole, eax

        loopJogo:
            INVOKE SetConsoleCursorPosition, hConsole, 0

            INVOKE GetAsyncKeyState, 34h
            and eax, 8000h
            jz checaNumPad4
            jmp voltaParaEscolha

            checaNumPad4:
            INVOKE GetAsyncKeyState, 64h
            and eax, 8000h
            jz direita
            jmp voltaParaEscolha


            direita:
                INVOKE GetAsyncKeyState, 44h
                and eax, 8000h
                jz direita2

                INVOKE GetAsyncKeyState, 53h
                and eax, 8000h
                jnz direita2

                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem1_x
                add ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je direita2
                cmp bl, '>'
                je direita2
                cmp bl, '<'
                je direita2
                cmp bl, 'v'
                je direita2
                cmp bl, 'b'
                je direita2
                cmp bl, 'B'
                je direita2
                cmp bl, 'p'
                je direita2
                cmp bl, 'P'
                je direita2
                inc personagem1_x

            direita2:
                INVOKE GetAsyncKeyState, 27h
                and eax, 8000h
                jz esquerda

                INVOKE GetAsyncKeyState, 28h
                and eax, 8000h
                jnz esquerda

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                add ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je esquerda
                cmp bl, '>'
                je esquerda
                cmp bl, '<'
                je esquerda
                cmp bl, 'v'
                je esquerda
                cmp bl, 'b'
                je esquerda
                cmp bl, 'B'
                je esquerda
                cmp bl, 'p'
                je esquerda
                cmp bl, 'P'
                je esquerda
                inc personagem2_x

            esquerda:
                INVOKE GetAsyncKeyState, 41h
                and eax, 8000h
                jz esquerda2

                INVOKE GetAsyncKeyState, 53h
                and eax, 8000h
                jnz esquerda2

                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem1_x
                sub ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je esquerda2
                cmp bl, '>'
                je esquerda2
                cmp bl, '<'
                je esquerda2
                cmp bl, 'v'
                je esquerda2
                cmp bl, 'b'
                je esquerda2
                cmp bl, 'B'
                je esquerda2
                cmp bl, 'p'
                je esquerda2
                cmp bl, 'P'
                je esquerda2
                dec personagem1_x

            esquerda2:
                INVOKE GetAsyncKeyState, 25h
                and eax, 8000h
                jz AndarCamarao
                
                INVOKE GetAsyncKeyState, 28h
                and eax, 8000h
                jnz AndarCamarao

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                sub ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je AndarCamarao
                cmp bl, '>'
                je AndarCamarao
                cmp bl, '<'
                je AndarCamarao
                cmp bl, 'v'
                je AndarCamarao
                cmp bl, 'b'
                je AndarCamarao
                cmp bl, 'B'
                je AndarCamarao
                cmp bl, 'p'
                je AndarCamarao
                cmp bl, 'P'
                je AndarCamarao
                dec personagem2_x

            AndarCamarao:
                cmp habilitarCamarao, 0
                je Dashe1

                cmp camaraoHP, 0
                je Dashe1

                cmp direcaoCamarao, 1
                je Camaraod

            Camaraoe:
                cmp camarao_x, 0
                jle inverteParaDireita

                mov eax, camarao_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, camarao_x
                dec ebx
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je inverteParaDireita
                cmp bl, '>'
                je inverteParaDireita
                cmp bl, '<'
                je inverteParaDireita
                cmp bl, 'v'
                je inverteParaDireita
                cmp bl, 'b'
                je inverteParaDireita
                cmp bl, 'B'
                je inverteParaDireita
                cmp bl, 'p'
                je inverteParaDireita
                cmp bl, 'P'
                je inverteParaDireita

                cmp escudodAtivo, 1
                jne andaCamaraoEsquerda

                mov eax, camarao_y
                cmp eax, hbescudo_y
                jne andaCamaraoEsquerda

                mov eax, camarao_x
                cmp eax, hbescudo_x
                je inverteParaDireita

            andaCamaraoEsquerda:        
                dec camarao_x
                jmp GravidadeCamarao

            inverteParaDireita:
                mov direcaoCamarao, 1
                jmp GravidadeCamarao

            Camaraod:
                mov eax, camarao_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, camarao_x
                inc ebx
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je inverteParaEsquerda
                cmp bl, '>'
                je inverteParaEsquerda
                cmp bl, '<'
                je inverteParaEsquerda
                cmp bl, 'v'
                je inverteParaEsquerda
                cmp bl, 'b'
                je inverteParaEsquerda
                cmp bl, 'B'
                je inverteParaEsquerda
                cmp bl, 'p'
                je inverteParaEsquerda
                cmp bl, 'P'
                je inverteParaEsquerda

                cmp escudoeAtivo, 1
                jne andaCamaraoDireita

                mov eax, camarao_y
                cmp eax, hbescudo_y
                jne andaCamaraoDireita

                mov eax, camarao_x
                cmp eax, hbescudo_x
                je inverteParaEsquerda
            
            andaCamaraoDireita:
                inc camarao_x
                jmp GravidadeCamarao

            inverteParaEsquerda:
                mov direcaoCamarao, 0
                jmp GravidadeCamarao

            GravidadeCamarao:
                cmp camarao_y, ALTURA_MAPA - 1
                jge chaoCamarao

                mov eax, camarao_y
                inc eax
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, camarao_x
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je chaoCamarao
                cmp bl, '>'
                je chaoCamarao
                cmp bl, '<'
                je chaoCamarao
                cmp bl, 'v'
                je chaoCamarao
                cmp bl, 'b'
                je chaoCamarao
                cmp bl, 'B'
                je chaoCamarao
                cmp bl, 'p'
                je chaoCamarao
                cmp bl, 'P'
                je chaoCamarao

            cairCamarao:
                inc camarao_y
                jmp Dashe1

            chaoCamarao:
                mov noARCamarao, 0
                jmp Dashe1


            Dashe1:
                cmp habilidadeDash, 0
                je Arco

                INVOKE GetAsyncKeyState, 53h
                and eax, 8000h
                jz Dashd1

                INVOKE GetAsyncKeyState, 41h
                and eax, 8000h
                jz Dashd1

                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem1_x
                sub ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Dashd1
                cmp bl, 'p'
                je Dashd1
                cmp bl, '#'
                je Dashd1
                cmp bl, 'B'
                je Dashd1
                cmp bl, 'P'
                je Dashd1
                cmp bl, '<'
                je Dashd1
                cmp bl, '>'
                je Dashd1
                cmp bl, 'v'
                je Dashd1

                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem1_x
                sub ebx, 2
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Tilese1
                cmp bl, 'p'
                je Tilese1
                cmp bl, '#'
                je Tilese1
                cmp bl, 'B'
                je Tilese1
                cmp bl, 'P'
                je Tilese1
                cmp bl, '<'
                je Tilese1
                cmp bl, '>'
                je Tilese1
                cmp bl, 'v'
                je Tilese1

                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem1_x
                sub ebx, 3
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Tilese2
                cmp bl, 'p'
                je Tilese2
                cmp bl, '#'
                je Tilese2
                cmp bl, 'B'
                je Tilese2
                cmp bl, 'P'
                je Tilese2
                cmp bl, '<'
                je Tilese2
                cmp bl, '>'
                je Tilese2
                cmp bl, 'v'
                je Tilese2

                sub personagem1_x, 3
                jmp Dashd1

            Tilese1:
                sub personagem1_x, 1
                jmp Dashd1
            Tilese2:
                sub personagem1_x, 2
                jmp Dashd1

            Dashd1:
                INVOKE GetAsyncKeyState, 53h
                and eax, 8000h
                jz Dashe2

                INVOKE GetAsyncKeyState, 44h
                and eax, 8000h
                jz Dashe2

                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem1_x
                add ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Dashe2
                cmp bl, 'p'
                je Dashe2
                cmp bl, '#'
                je Dashe2
                cmp bl, 'B'
                je Dashe2
                cmp bl, 'P'
                je Dashe2
                cmp bl, '<'
                je Dashe2
                cmp bl, '>'
                je Dashe2
                cmp bl, 'v'
                je Dashe2

                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem1_x
                add ebx, 2
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Tilesd1
                cmp bl, 'p'
                je Tilesd1
                cmp bl, '#'
                je Tilesd1
                cmp bl, 'B'
                je Tilesd1
                cmp bl, 'P'
                je Tilesd1
                cmp bl, '<'
                je Tilesd1
                cmp bl, '>'
                je Tilesd1
                cmp bl, 'v'
                je Tilesd1

                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem1_x
                add ebx, 3
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Tilesd2
                cmp bl, 'p'
                je Tilesd2
                cmp bl, '#'
                je Tilesd2
                cmp bl, 'B'
                je Tilesd2
                cmp bl, 'P'
                je Tilesd2
                cmp bl, '<'
                je Tilesd2
                cmp bl, '>'
                je Tilesd2
                cmp bl, 'v'
                je Tilesd2

                add personagem1_x, 3
                jmp Dashe2

            Tilesd1:
                add personagem1_x, 1
                jmp Dashe2
            Tilesd2:
                add personagem1_x, 2
                jmp Dashe2

            Dashe2:
                INVOKE GetAsyncKeyState, 28h
                and eax, 8000h
                jz Dashd2

                INVOKE GetAsyncKeyState, 25h
                and eax, 8000h
                jz Dashd2

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                sub ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Dashd2
                cmp bl, 'p'
                je Dashd2
                cmp bl, '#'
                je Dashd2
                cmp bl, 'B'
                je Dashd2
                cmp bl, 'P'
                je Dashd2
                cmp bl, '<'
                je Dashd2
                cmp bl, '>'
                je Dashd2
                cmp bl, 'v'
                je Dashd2

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                sub ebx, 2
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Tilese1e
                cmp bl, 'p'
                je Tilese1e
                cmp bl, '#'
                je Tilese1e
                cmp bl, 'B'
                je Tilese1e
                cmp bl, 'P'
                je Tilese1e
                cmp bl, '<'
                je Tilese1e
                cmp bl, '>'
                je Tilese1e
                cmp bl, 'v'
                je Tilese1e

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                sub ebx, 3
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Tilese2e
                cmp bl, 'p'
                je Tilese2e
                cmp bl, '#'
                je Tilese2e
                cmp bl, 'B'
                je Tilese2e
                cmp bl, 'P'
                je Tilese2e
                cmp bl, '<'
                je Tilese2e
                cmp bl, '>'
                je Tilese2e
                cmp bl, 'v'
                je Tilese2e

                sub personagem2_x, 3
                jmp Dashd2

            Tilese1e:
                sub personagem2_x, 1
                jmp Dashd2
            Tilese2e:
                sub personagem2_x, 2
                jmp Dashd2

            Dashd2:
                INVOKE GetAsyncKeyState, 28h
                and eax, 8000h
                jz Arco

                INVOKE GetAsyncKeyState, 27h
                and eax, 8000h
                jz Arco

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                add ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Arco
                cmp bl, 'p'
                je Arco
                cmp bl, '#'
                je Arco
                cmp bl, 'B'
                je Arco
                cmp bl, 'P'
                je Arco
                cmp bl, '<'
                je Arco
                cmp bl, '>'
                je Arco
                cmp bl, 'v'
                je Arco

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                add ebx, 2
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Tilesd1d
                cmp bl, 'p'
                je Tilesd1d
                cmp bl, '#'
                je Tilesd1d
                cmp bl, 'B'
                je Tilesd1d
                cmp bl, 'P'
                je Tilesd1d
                cmp bl, '<'
                je Tilesd1d
                cmp bl, '>'
                je Tilesd1d
                cmp bl, 'v'
                je Tilesd1d

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                add ebx, 3
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'b'
                je Tilesd2d
                cmp bl, 'p'
                je Tilesd2d
                cmp bl, '#'
                je Tilesd2d
                cmp bl, 'B'
                je Tilesd2d
                cmp bl, 'P'
                je Tilesd2d
                cmp bl, '<'
                je Tilesd2d
                cmp bl, '>'
                je Tilesd2d
                cmp bl, 'v'
                je Tilesd2d

                add personagem2_x, 3
                jmp Arco

            Tilesd1d:
                add personagem2_x, 1
                jmp Arco
            Tilesd2d:
                add personagem2_x, 2
                jmp Arco

            Arco:
                cmp habilidadeArco, 0
                je Atiradore

                INVOKE GetAsyncKeyState, 53h
                and eax, 8000h
                jz MoverFlecha

                cmp flechaAtiva, 0
                jne MoverFlecha

                flechaE:
                    INVOKE GetAsyncKeyState, 41h
                    and eax, 8000h
                    jz flechaD

                    mov flechaAtiva, -1
                    jmp iniciaFlecha

                flechaD:
                    INVOKE GetAsyncKeyState, 44h
                    and eax, 8000h
                    jz MoverFlecha

                    mov flechaAtiva, 1
                    jmp iniciaFlecha

                iniciaFlecha:
                    mov eax, personagem1_x
                    mov flecha_x, eax
                    mov eax, personagem1_y
                    mov flecha_y, eax

            MoverFlecha:
                cmp flechaAtiva, 0
                je Atiradore

                cmp flechaAtiva, -1
                je retrocederFlecha

                avancarFlecha:
                    mov eax, flecha_y
                    mov ebx, LARGURA_MAPA
                    mul ebx
                    mov ebx, flecha_x
                    add ebx, 1
                    add eax, ebx
                    mov bl, byte ptr [mapa + eax]
                    cmp bl, 'b'
                    je alternaBotao1
                    cmp bl, 'p'
                    je alternaBotao2
                    cmp bl, '#'
                    je desativacao
                    cmp bl, 'B'
                    je desativacao
                    cmp bl, 'P'
                    je desativacao
                    cmp bl, '<'
                    je desativacao
                    cmp bl, '>'
                    je desativacao
                    cmp bl, 'v'
                    je desativacao
                    
                    cmp escudoeAtivo, 1
                    jne checaCamarao1

                    mov eax, flecha_y
                    cmp eax, hbescudo_y
                    jne checaCamarao1

                    mov eax, flecha_x
                    inc eax
                    cmp eax, hbescudo_x
                    je  desativacao

                checaCamarao1:
                    mov eax, flecha_y
                    cmp eax, camarao_y
                    jne ChecaAliado1

                    mov eax, flecha_x
                    cmp eax, camarao_x
                    jne ChecaAliado1

                    dec camaraoHP
                    jmp desativacao

                ChecaAliado1:
                    mov eax, flecha_y
                    cmp eax, personagem2_y
                    jne FlechaContinua1

                    mov eax, flecha_x
                    cmp eax, personagem2_x
                    jne FlechaContinua1

                    jmp resetaJogadores
                
                FlechaContinua1:
                    inc flecha_x
                    jmp atiradore

                retrocederFlecha:
                    mov eax, flecha_y
                    mov ebx, LARGURA_MAPA
                    mul ebx
                    mov ebx, flecha_x
                    sub ebx, 1
                    add eax, ebx
                    mov bl, byte ptr [mapa + eax]
                    cmp bl, 'b'
                    je alternaBotao1
                    cmp bl, 'p'
                    je alternaBotao2
                    cmp bl, '#'
                    je desativacao
                    cmp bl, 'B'
                    je desativacao
                    cmp bl, 'P'
                    je desativacao
                    cmp bl, '<'
                    je desativacao
                    cmp bl, '>'
                    je desativacao
                    cmp bl, 'v'
                    je desativacao

                    cmp escudodAtivo, 1
                    jne ChecaAliado2

                    mov eax, flecha_y
                    cmp eax, hbescudo_y
                    jne ChecaAliado2

                    mov eax, flecha_x
                    inc eax
                    cmp eax, hbescudo_x
                    je  desativacao
                
                ChecaAliado2:
                    mov eax, flecha_y
                    cmp eax, personagem2_y
                    jne FlechaContinua2

                    mov eax, flecha_x
                    cmp eax, personagem2_x
                    jne FlechaContinua2

                    jmp resetaJogadores

                FlechaContinua2:
                    dec flecha_x
                    jmp Atiradore

                alternaBotao1:
                    mov flechaAtiva, 0
                    cmp porta1Aberta, 0
                    jne fechaPorta1

                abrePorta1:
                    mov porta1Aberta, 1
                    mov esi, 0

                loopAbrePorta1:
                    cmp esi, 377
                    jge Atiradore
                    cmp byte ptr [mapa + esi], 'B'
                    jne proxAbre1
                    mov byte ptr [mapa + esi], ' '

                proxAbre1:
                    inc esi
                    jmp loopAbrePorta1

                fechaPorta1:
                    mov porta1Aberta, 0
                    mov esi, 0
                loopFechaPorta1:
                    cmp esi, 377
                    jge Atiradore
                    cmp byte ptr [mapaOriginal + esi], 'B'
                    jne proxFecha1
                    mov byte ptr [mapa + esi], 'B'
                proxFecha1:
                    inc esi
                    jmp loopFechaPorta1

                alternaBotao2:
                    mov flechaAtiva, 0
                    cmp porta2Aberta, 0
                    jne fechaPorta2

                abrePorta2:
                    mov porta2Aberta, 1
                    mov esi, 0
                loopAbrePorta2:
                    cmp esi, 377
                    jge Atiradore
                    cmp byte ptr [mapa + esi], 'P'
                    jne proxAbre2
                    mov byte ptr [mapa + esi], ' '
                proxAbre2:
                    inc esi
                    jmp loopAbrePorta2

                fechaPorta2:
                    mov porta2Aberta, 0
                    mov esi, 0
                loopFechaPorta2:
                    cmp esi, 377
                    jge Atiradore
                    cmp byte ptr [mapaOriginal + esi], 'P'
                    jne proxFecha2
                    mov byte ptr [mapa + esi], 'P'
                proxFecha2:
                    inc esi
                    jmp loopFechaPorta2

                desativacao: 
                    mov flechaAtiva, 0
                    jmp Atiradore

            Atiradore:
                cmp temAtirador_e, 0         
                je Atiradord

                cmp tiroAtivo_e, 1           
                je MoverTiroe

                mov eax, atirador_x_e
                mov tiro_x_e, eax
                mov eax, atirador_y_e
                mov tiro_y_e, eax
                mov tiroAtivo_e, 1

            MoverTiroe:
                dec tiro_x_e                  

                cmp escudoAtivo, 1
                jne ChecaEscudod
                mov eax, tiro_x_e

                cmp eax, hbescudo_x
                jne ChecaEscudod
                mov eax, tiro_y_e

                cmp eax, hbescudo_y
                je desativaTiroe

            ChecaEscudod:
                cmp escudodAtivo, 1
                jne checaParedeTiroe
                mov eax, tiro_x_e

                cmp eax, hbescudo_x
                jne checaParedeTiroe
                mov eax, tiro_y_e

                cmp eax, hbescudo_y
                je desativaTiroe

            checaParedeTiroe:
                mov eax, tiro_y_e
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, tiro_x_e

                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je desativaTiroe
                cmp bl, 'b'
                je desativaTiroe
                cmp bl, 'B'
                je desativaTiroe
                cmp bl, 'p'
                je desativaTiroe
                cmp bl, 'P'
                je desativaTiroe
                cmp bl, '<'
                je desativaTiroe
                cmp bl, '>'
                je desativaTiroe
                cmp bl, 'v'
                je desativaTiroe

                jmp Atiradord

            desativaTiroe:
                mov tiroAtivo_e, 0
            
            Atiradord:
                cmp temAtirador_d, 0         
                je Atiradoru

                cmp tiroAtivo_d, 1           
                je MoverTirod

                mov eax, atirador_x_d
                mov tiro_x_d, eax
                mov eax, atirador_y_d
                mov tiro_y_d, eax
                mov tiroAtivo_d, 1

            MoverTirod:
                inc tiro_x_d                  

                cmp escudoAtivo, 1
                jne checaEscudoe
                mov eax, tiro_x_d

                cmp eax, hbescudo_x
                jne checaEscudoe
                mov eax, tiro_y_d

                cmp eax, hbescudo_y
                je desativaTirod
            
            checaEscudoe:
                cmp escudoeAtivo, 1
                jne checaParedeTirod
                mov eax, tiro_x_d

                cmp eax, hbescudo_x
                jne checaParedeTirod
                mov eax, tiro_y_d

                cmp eax, hbescudo_y
                je desativaTirod

            checaParedeTirod:
                mov eax, tiro_y_d
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, tiro_x_d

                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je desativaTirod
                cmp bl, 'b'
                je desativaTirod
                cmp bl, 'B'
                je desativaTirod
                cmp bl, 'p'
                je desativaTirod
                cmp bl, 'P'
                je desativaTirod
                cmp bl, '<'
                je desativaTirod
                cmp bl, '>'
                je desativaTirod
                cmp bl, 'v'
                je desativaTirod

                jmp Atiradoru

            desativaTirod:
                mov tiroAtivo_d, 0

            Atiradoru:
                cmp temAtirador_u, 0         
                je EscudoModo

                cmp tiroAtivo_u, 1           
                je MoverTirou

                mov eax, atirador_x_u
                mov tiro_x_u, eax
                mov eax, atirador_y_u
                mov tiro_y_u, eax
                mov tiroAtivo_u, 1

            MoverTirou:
                dec tiro_y_u                  

                cmp escudoAtivo, 1
                jne checauEscudoe
                mov eax, tiro_x_u

                cmp eax, hbescudo_x
                jne checauEscudoe
                mov eax, tiro_y_u

                cmp eax, hbescudo_y
                je desativaTirou

            checauEscudoe:
                cmp escudoeAtivo, 1
                jne checauEscudod
                mov eax, tiro_x_u

                cmp eax, hbescudo_x
                jne checauEscudod
                mov eax, tiro_y_u

                cmp eax, hbescudo_y
                je desativaTirou
            
            checauEscudod:
                cmp escudodAtivo, 1
                jne checaParedeTirou
                mov eax, tiro_x_u

                cmp eax, hbescudo_x
                jne checaParedeTirou
                mov eax, tiro_y_u

                cmp eax, hbescudo_y
                je desativaTirou

            checaParedeTirou:
                mov eax, tiro_y_u
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, tiro_x_u

                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je desativaTirou
                cmp bl, 'b'
                je desativaTirou
                cmp bl, 'B'
                je desativaTirou
                cmp bl, 'p'
                je desativaTirou
                cmp bl, 'P'
                je desativaTirou
                cmp bl, '<'
                je desativaTirou
                cmp bl, '>'
                je desativaTirou
                cmp bl, 'v'
                je desativaTirou

                jmp EscudoModo

            desativaTirou:
                mov tiroAtivo_u, 0

            EscudoModo:
                cmp habilidadeEscudo,0
                je pulo

                mov escudoAtivo, 0
                mov escudoeAtivo, 0
                mov escudodAtivo, 0

                INVOKE GetAsyncKeyState, 28h
                and eax, 8000h
                jnz checaDirecaoEscudo1

                mov estadoEscudo, 0
                jmp pulo

            checaDirecaoEscudo1:
                INVOKE GetAsyncKeyState, 26h
                and eax, 8000h
                jz checaDirecaoEscudo2
                mov estadoEscudo, 1
            
            checaDirecaoEscudo2:
                INVOKE GetAsyncKeyState, 25h
                and eax, 8000h
                jz checaDirecaoEscudo3
                mov estadoEscudo, 2

            checaDirecaoEscudo3:
                INVOKE GetAsyncKeyState, 27h
                and eax, 8000h
                jz aplicaEscudo
                mov estadoEscudo, 3

            aplicaEscudo:
                cmp estadoEscudo, 1
                je EscudoPlataforma

                cmp estadoEscudo, 2
                je EscudoeBlock

                cmp estadoEscudo, 3
                je EscudodBlock

                jmp pulo

            EscudoPlataforma:
                mov eax, personagem2_y
                cmp eax, 0
                je  sem_escudo              
                dec eax
                mov hbescudo_y, eax

                mov escudoAtivo, 1
                mov eax, personagem2_x
                mov hbescudo_x, eax
                jmp pulo

                sem_escudo:
                    mov escudoAtivo, 0
                    jmp pulo

            EscudoeBlock:
                mov eax, personagem2_x
                cmp eax, 0
                je  sem_escudoe              
                dec eax
                mov hbescudo_x, eax

                mov escudoeAtivo, 1

                mov eax, personagem2_y
                mov hbescudo_y, eax
                jmp pulo

                sem_escudoe:
                    mov escudoeAtivo, 0
                    jmp pulo

            EscudodBlock:
                mov eax, personagem2_x
                cmp eax, 0
                je  sem_escudod              
                inc eax
                mov hbescudo_x, eax

                mov escudodAtivo, 1

                mov eax, personagem2_y
                mov hbescudo_y, eax
                jmp pulo

                sem_escudod:
                    mov escudodAtivo, 0
                    jmp pulo

            pulo:
                cmp noAR, 0
                jne pulo2

                INVOKE GetAsyncKeyState, 57h
                and eax, 8000h
                jz pulo2

                INVOKE GetAsyncKeyState, 53h
                and eax, 8000h
                jnz pulo2

                mov noAr, 1
                mov velocidadeAtual, velocidade
                mov ebx, velocidadeAtual
                add personagem1_y, ebx

            pulo2:
                cmp noAR2, 0
                jne gravidade

                INVOKE GetAsyncKeyState, 26h
                and eax, 8000h
                jz gravidade

                INVOKE GetAsyncKeyState, 28h
                and eax, 8000h
                jnz gravidade

                mov noAr2, 1
                mov velocidadeAtual, velocidade
                mov ebx, velocidadeAtual
                add personagem2_y, ebx

            gravidade:
                mov eax, personagem1_y
                add eax, 1
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, personagem1_x
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je chao
                cmp bl, '>'
                je chao
                cmp bl, '<'
                je chao
                cmp bl, 'v'
                je chao
                cmp bl, 'b'
                je chao
                cmp bl, 'B'
                je chao
                cmp bl, 'p'
                je chao
                cmp bl, 'P'
                je chao

                cmp escudoAtivo, 1
                jne cair

                mov eax, personagem1_x
                cmp eax, hbescudo_x
                jne cair

                mov eax, personagem1_y
                inc eax
                cmp eax, hbescudo_y
                je  chao

            cair:
                inc personagem1_y
                jmp gravidade2

            chao:
                mov noAr, 0

            gravidade2:
                mov eax, personagem2_y
                add eax, 1
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, personagem2_x
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je chao2
                cmp bl, '>'
                je chao2
                cmp bl, '<'
                je chao2
                cmp bl, 'v'
                je chao2
                cmp bl, 'b'
                je chao2
                cmp bl, 'B'
                je chao2
                cmp bl, 'p'
                je chao2
                cmp bl, 'P'
                je chao2
            
            cair2:
                inc personagem2_y
                jmp checaMoeda

                chao2:
                    mov noAr2, 0

            checaMoeda:
                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, personagem1_x
                cmp byte ptr [mapa + eax], '$'
                jne checaMoeda2
                mov byte ptr [mapa + eax], ' '
                inc moedasColetadas

            checaMoeda2:
                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, personagem2_x
                cmp byte ptr [mapa + eax], '$'
                jne checaArmadilha
                mov byte ptr [mapa + eax], ' '
                inc moedasColetadas

            checaArmadilha:
                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, personagem1_x
                mov bl, byte ptr [mapa + eax]
                cmp bl, '^'
                je resetaJogadores

                cmp tiroAtivo_e, 1
                jne checatirod
                mov eax, personagem1_x
                cmp eax, tiro_x_e
                jne checatirod
                mov eax, personagem1_y
                cmp eax, tiro_y_e
                je resetaJogadores

                checatirod:
                cmp tiroAtivo_d, 1
                jne checatirou
                mov eax, personagem1_x
                cmp eax, tiro_x_d
                jne checatirou
                mov eax, personagem1_y
                cmp eax, tiro_y_d
                je resetaJogadores

                checatirou:
                cmp tiroAtivo_u, 1
                jne checaCamarao
                mov eax, personagem1_x
                cmp eax, tiro_x_u
                jne checaCamarao
                mov eax, personagem1_y
                cmp eax, tiro_y_u
                je resetaJogadores

                checaCamarao:              
                    cmp camaraoHP, 0
                    je checaArmadilha2
                    mov eax, personagem1_x
                    cmp eax, camarao_x
                    jne checaArmadilha2
                    mov eax, personagem1_y
                    cmp eax, camarao_y
                    je resetaJogadores

            checaArmadilha2:
                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, personagem2_x
                mov bl, byte ptr [mapa + eax]
                cmp bl, '^'
                je resetaJogadores

                cmp tiroAtivo_e, 1
                jne checatirod2
                mov eax, personagem2_x
                cmp eax, tiro_x_e
                jne checatirod2
                mov eax, personagem2_y
                cmp eax, tiro_y_e
                je resetaJogadores

                checatirod2:
                cmp tiroAtivo_d, 1
                jne checatirou2
                mov eax, personagem2_x
                cmp eax, tiro_x_d
                jne checatirou2
                mov eax, personagem2_y
                cmp eax, tiro_y_d
                je resetaJogadores

                checatirou2:
                cmp tiroAtivo_u, 1
                jne checaCamarao2
                mov eax, personagem2_x
                cmp eax, tiro_x_u
                jne checaCamarao2
                mov eax, personagem2_y
                cmp eax, tiro_y_u
                je resetaJogadores

                checaCamarao2:
                cmp camaraoHP, 0
                je checaPlayer1Portal
                mov eax, personagem2_x
                cmp eax, camarao_x
                jne checaPlayer1Portal
                mov eax, personagem2_y
                cmp eax, camarao_y
                jne checaPlayer1Portal

            resetaJogadores:
                mov tiroAtivo_e, 0
                mov tiroAtivo_d, 0
                mov tiroAtivo_u, 0
                mov flechaAtiva, 0
                mov porta1Aberta, 0
                mov porta2Aberta, 0
                mov moedasColetadas, 0
                mov esi, 0
            loopRestauraMapaReset:
                cmp esi, 377
                jge fimRestauraMapaReset
                mov al, byte ptr [mapaOriginal + esi]
                mov byte ptr [mapa + esi], al
                inc esi
                jmp loopRestauraMapaReset
            fimRestauraMapaReset:

                mov ebx, reset1_x
                mov ecx, reset1_y
                mov personagem1_x, ebx
                mov personagem1_y, ecx
                mov noAR, 0

                mov ebx, reset2_x
                mov ecx, reset2_y
                mov personagem2_x, ebx
                mov personagem2_y, ecx
                mov noAR2, 0

            checaPlayer1Portal:
                mov eax, personagem1_y
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, personagem1_x
                mov bl, byte ptr [mapa + eax]
                cmp bl, 'O'
                jne resetaTimer1
                inc tempoPortal1
                jmp checaPlayer2Portal

            resetaTimer1:
                    mov tempoPortal1, 0

            checaPlayer2Portal:
            mov eax, personagem2_y
            mov ebx, LARGURA_MAPA
            mul ebx
            add eax, personagem2_x
            mov bl, byte ptr [mapa + eax]
            cmp bl, '0'
            jne resetaTimer2
            inc tempoPortal2
            jmp avaliaCondicaoVitoria

            resetaTimer2:
                mov tempoPortal2, 0

            avaliaCondicaoVitoria:
                cmp temPortal1, 1
                jne somentePortal2

                cmp temPortal2, 1
                jne somentePortal1

                cmp tempoPortal1, TEMPO_PORTAL_REQ
                jge checaTempoP2
                jmp desenho
            checaTempoP2:
                cmp tempoPortal2, TEMPO_PORTAL_REQ
                jge vitoriaFase
                jmp desenho

            somentePortal1:
                cmp tempoPortal1, TEMPO_PORTAL_REQ
                jl desenho
                jmp vitoriaFase

            somentePortal2:
                cmp temPortal2, 1
                je checaTempoSoP2
                jmp desenho
            checaTempoSoP2:
                cmp tempoPortal2, TEMPO_PORTAL_REQ
                jl desenho

            vitoriaFase:
                mov eax, moedasColetadas
                add pontuacaoTotal, eax

            voltaParaEscolha:
                INVOKE WriteConsoleA, hConsole, ADDR limparTela, 7, ADDR bytesEscritos, 0
                jmp escolha

        desenho:
        mov linha, 0

        loopLinhas:

        mov coluna, 0

            loopColunas:
                mov eax, linha
                mov ebx, LARGURA_MAPA
                mul ebx
                add eax, coluna

                mov cl, byte ptr [mapa + eax]

                verificaColuna:
                    mov edx, personagem1_x
                    cmp coluna, edx
                    jne verificaColuna2

                    verificaLinha:
                        mov edx, personagem1_y
                        cmp linha, edx
                        jne verificaColuna2

                    imprimePersonagem:
                        INVOKE WriteConsoleA, hConsole, ADDR personagem1, 1, ADDR bytesEscritos, 0
                        jmp proximoTile
                        
                verificaColuna2:
                    mov edx, personagem2_x
                    cmp coluna, edx
                    jne verificaColunaCamarao

                    verificaLinha2:
                        mov edx, personagem2_y
                        cmp linha, edx
                        jne verificaColunaCamarao

                    imprimePersonagem2:
                        INVOKE WriteConsoleA, hConsole, ADDR personagem2, 1, ADDR bytesEscritos, 0
                        jmp proximoTile

                verificaColunaCamarao:
                    cmp habilitarCamarao, 0
                    je verificaColunaEscudo

                    cmp camaraoHP, 0
                    je verificaColunaEscudo

                    mov edx, camarao_x
                    cmp coluna, edx

                    jne verificaColunaEscudo

                    verificaLinhaCamarao:
                        mov edx, camarao_y
                        cmp linha, edx
                        jne verificaColunaEscudo

                    imprimeCamarao:
                        INVOKE WriteConsoleA, hConsole, ADDR camarao, 1, ADDR bytesEscritos, 0
                        jmp proximoTile

                verificaColunaEscudo:
                    cmp escudoAtivo, 1
                    jne verificaColunaEscudoe

                    mov edx, hbescudo_x
                    cmp coluna, edx
                    jne verificaColunaEscudoe

                    verificaLinhaEscudo:
                        mov edx, hbescudo_y
                        cmp linha, edx
                        jne verificaColunaEscudoe

                    imprimeEscudo:
                        INVOKE WriteConsoleA, hConsole, ADDR escudo, 1, ADDR bytesEscritos, 0
                        jmp proximoTile

                 verificaColunaEscudoe:
                    cmp escudoeAtivo, 1
                    jne verificaColunaEscudod

                    mov edx, hbescudo_x
                    cmp coluna, edx
                    jne verificaColunaEscudod

                    verificaLinhaEscudoe:
                        mov edx, hbescudo_y
                        cmp linha, edx
                        jne verificaColunaEscudod

                    imprimeEscudoe:
                        INVOKE WriteConsoleA, hConsole, ADDR escudoe, 1, ADDR bytesEscritos, 0
                        jmp proximoTile
                        
                 verificaColunaEscudod:
                    cmp escudodAtivo, 1
                    jne verificaColunaFlecha

                    mov edx, hbescudo_x
                    cmp coluna, edx
                    jne verificaColunaFlecha

                    verificaLinhaEscudod:
                        mov edx, hbescudo_y
                        cmp linha, edx
                        jne verificaColunaFlecha

                    imprimeEscudod:
                        INVOKE WriteConsoleA, hConsole, ADDR escudod, 1, ADDR bytesEscritos, 0
                        jmp proximoTile

                 verificaColunaFlecha:
                    cmp flechaAtiva, 0
                    je verificaColunaTiroe

                    mov edx, flecha_x
                    cmp coluna, edx
                    jne verificaColunaTiroe

                    verificaLinhaFlecha:
                        mov edx, flecha_y
                        cmp linha, edx
                        jne verificaColunaTiroe

                    imprimeFlecha:
                        INVOKE WriteConsoleA, hConsole, ADDR flecha, 1, ADDR bytesEscritos, 0
                        jmp proximoTile
                        
                verificaColunaTiroe:
                    cmp tiroAtivo_e, 1
                    jne verificaColunaTirod

                    mov edx, tiro_x_e
                    cmp coluna, edx
                    jne verificaColunaTirod

                    mov edx, tiro_y_e
                    cmp linha, edx
                    jne verificaColunaTirod

                    INVOKE WriteConsoleA, hConsole, ADDR tiro, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                verificaColunaTirod:
                    cmp tiroAtivo_d, 1
                    jne verificaColunaTirou

                    mov edx, tiro_x_d
                    cmp coluna, edx
                    jne verificaColunaTirou

                    mov edx, tiro_y_d
                    cmp linha, edx
                    jne verificaColunaTirou

                    INVOKE WriteConsoleA, hConsole, ADDR tiro, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                verificaColunaTirou:
                    cmp tiroAtivo_u, 1
                    jne continua

                    mov edx, tiro_x_u
                    cmp coluna, edx
                    jne continua

                    mov edx, tiro_y_u
                    cmp linha, edx
                    jne continua

                    INVOKE WriteConsoleA, hConsole, ADDR tiro, 1, ADDR bytesEscritos, 0
                    jmp proximoTile
                        
                continua:
                    cmp cl, '#'
                    je imprimeParede

                    cmp cl, '^'
                    je imprimeArmadilha

                    cmp cl, 'O'
                    je imprimePortal1

                    cmp cl, '0'
                    je imprimePortal2

                    cmp cl, '>'
                    je imprimeAtiradore

                    cmp cl, '<'
                    je imprimeAtiradord

                    cmp cl, 'v'
                    je imprimeAtiradoru

                    cmp cl, '$'
                    je imprimeMoeda

                    cmp cl, 'b'
                    je imprimeBotao1

                    cmp cl, 'B'
                    je imprimePorta1

                    cmp cl, 'p'
                    je imprimeBotao2

                    cmp cl, 'P'
                    je imprimePorta2

                imprimeVazio:
                    INVOKE WriteConsoleA, hConsole, ADDR vazio, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimePortal1:
                    INVOKE WriteConsoleA, hConsole, ADDR portal1, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimePortal2:
                    INVOKE WriteConsoleA, hConsole, ADDR portal2, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimeArmadilha:
                    INVOKE WriteConsoleA, hConsole, ADDR armadilha, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimeParede:
                    INVOKE WriteConsoleA, hConsole, ADDR parede, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimeAtiradore:
                    INVOKE WriteConsoleA, hConsole, ADDR atirador_e, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimeAtiradord:
                    INVOKE WriteConsoleA, hConsole, ADDR atirador_d, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimeAtiradoru:
                    INVOKE WriteConsoleA, hConsole, ADDR atirador_u, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimeMoeda:
                    INVOKE WriteConsoleA, hConsole, ADDR moeda, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimeBotao1:
                    INVOKE WriteConsoleA, hConsole, ADDR botao1, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimePorta1:
                    INVOKE WriteConsoleA, hConsole, ADDR porta1, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimeBotao2:
                    INVOKE WriteConsoleA, hConsole, ADDR botao2, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                imprimePorta2:
                    INVOKE WriteConsoleA, hConsole, ADDR porta2, 1, ADDR bytesEscritos, 0
                    jmp proximoTile

                proximoTile:
                inc coluna
                cmp coluna, LARGURA_MAPA
                jl loopColunas

        INVOKE WriteConsoleA, hConsole, ADDR quebra_de_linha, 2, ADDR bytesEscritos, 0
        inc linha
        cmp linha, ALTURA_MAPA
        jl loopLinhas

        mov eax, moedasColetadas
        xor edx, edx
        mov ebx, 10
        div ebx
        add al, '0'
        mov moedasStr[0], al
        add dl, '0'
        mov moedasStr[1], dl
        INVOKE WriteConsoleA, hConsole, ADDR fraseMoedas, 12, ADDR bytesEscritos, 0
        INVOKE WriteConsoleA, hConsole, ADDR avisoVoltarFase, tamAvisoVoltarFase, ADDR bytesEscritos, 0

        INVOKE Sleep, 50
        jmp loopJogo

        INVOKE ExitProcess, 0
    main ENDP

END main
