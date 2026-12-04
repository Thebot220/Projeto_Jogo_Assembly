.386
.model flat, stdcall
.stack 4096
OPTION LJMP

includelib kernel32.lib
includelib user32.lib
includelib gdi32.lib

; ==============================================================================
; Estruturas Win32 (declaradas manualmente para não depender de windows.inc)
; ==============================================================================
WNDCLASSEXA STRUCT
    cbSize          DWORD ?
    style           DWORD ?
    lpfnWndProc     DWORD ?
    cbClsExtra      DWORD ?
    cbWndExtra      DWORD ?
    hInstance       DWORD ?
    hIcon           DWORD ?
    hCursor         DWORD ?
    hbrBackground   DWORD ?
    lpszMenuName    DWORD ?
    lpszClassName   DWORD ?
    hIconSm         DWORD ?
WNDCLASSEXA ENDS

WINMSG STRUCT
    hwnd            DWORD ?
    message         DWORD ?
    wParam          DWORD ?
    lParam          DWORD ?
    time            DWORD ?
    pt_x            DWORD ?
    pt_y            DWORD ?
WINMSG ENDS

RECT STRUCT
    left            DWORD ?
    top             DWORD ?
    right           DWORD ?
    bottom          DWORD ?
RECT ENDS

BITMAPINFOHEADER STRUCT
    biSize          DWORD ?
    biWidth         SDWORD ?
    biHeight        SDWORD ?
    biPlanes        WORD ?
    biBitCount      WORD ?
    biCompression   DWORD ?
    biSizeImage     DWORD ?
    biXPelsPerMeter SDWORD ?
    biYPelsPerMeter SDWORD ?
    biClrUsed       DWORD ?
    biClrImportant  DWORD ?
BITMAPINFOHEADER ENDS

; ==============================================================================
; Protótipos das Funções Nativas do Windows (Win32 API)
; ==============================================================================
ExitProcess PROTO, dwExitCode:DWORD
GetStdHandle PROTO, nStdHandle:DWORD
WriteConsoleA PROTO, hConsoleOutput:DWORD, lpBuffer:PTR BYTE, nNumberOfCharsToWrite:DWORD, lpNumberOfCharsWritten:PTR DWORD, lpReserved:PTR DWORD
Sleep PROTO, dwMilliseconds:DWORD
GetAsyncKeyState PROTO, vKey:DWORD
CreateFileA PROTO, lpFileName:PTR BYTE, dwDesiredAccess:DWORD, dwShareMode:DWORD, lpSecurityAttributes:PTR DWORD, dwCreationDisposition:DWORD, dwFlagsAndAttributes:DWORD, hTemplateFile:DWORD
ReadFile PROTO, hFile:DWORD, lpBuffer:PTR BYTE, nNumberOfBytesToRead:DWORD, lpNumberOfBytesRead:PTR DWORD, lpOverlapped:PTR DWORD
CloseHandle PROTO, hObject:DWORD
ReadConsoleA PROTO, hConsoleInput:DWORD, lpBuffer:PTR BYTE, nNumberOfCharsToRead:DWORD, lpNumberOfCharsRead:PTR DWORD, pInputControl:PTR DWORD
FlushConsoleInputBuffer PROTO, hConsoleInput:DWORD
SetConsoleOutputCP PROTO, wCodePageID:DWORD

GetModuleHandleA PROTO, lpModuleName:DWORD
LoadCursorA PROTO, hInstance:DWORD, lpCursorName:DWORD
RegisterClassExA PROTO, lpwcx:PTR WNDCLASSEXA
CreateWindowExA PROTO, dwExStyle:DWORD, lpClassName:PTR BYTE, lpWindowName:PTR BYTE, dwStyle:DWORD, X:DWORD, Y:DWORD, nWidth:DWORD, nHeight:DWORD, hWndParent:DWORD, hMenu:DWORD, hInstance:DWORD, lpParam:DWORD
ShowWindow PROTO, hWnd:DWORD, nCmdShow:DWORD
UpdateWindow PROTO, hWnd:DWORD
DefWindowProcA PROTO, hWnd:DWORD, Msg:DWORD, wParam:DWORD, lParam:DWORD
PeekMessageA PROTO, lpMsg:PTR WINMSG, hWnd:DWORD, wMsgFilterMin:DWORD, wMsgFilterMax:DWORD, wRemoveMsg:DWORD
TranslateMessage PROTO, lpMsg:PTR WINMSG
DispatchMessageA PROTO, lpMsg:PTR WINMSG
GetDC PROTO, hWnd:DWORD
ReleaseDC PROTO, hWnd:DWORD, hDC:DWORD
AdjustWindowRect PROTO, lpRect:PTR RECT, dwStyle:DWORD, bMenu:DWORD
SetWindowTextA PROTO, hWnd:DWORD, lpString:PTR BYTE
StretchDIBits PROTO, hdc:DWORD, xDest:DWORD, yDest:DWORD, DestWidth:DWORD, DestHeight:DWORD, xSrc:DWORD, ySrc:DWORD, SrcWidth:DWORD, SrcHeight:DWORD, lpBits:DWORD, lpbmi:DWORD, iUsage:DWORD, rop:DWORD

; Protótipo C (cdecl) para manter exatamente a convenção de pilha da draw_sprite
draw_sprite PROTO C, posX:DWORD, posY:DWORD, pSprite:PTR BYTE

.const
    LARGURA_MAPA        EQU 29
    ALTURA_MAPA         EQU 13
    TILE_SIZE           EQU 16
    SCR_W_CONST         EQU 464         ; 29 * 16 pixels
    SCR_H_CONST         EQU 208         ; 13 * 16 pixels
    TOTAL_PIXELS        EQU 96512       ; 464 * 208
    JANELA_W            EQU 928         ; Escala 2x na tela
    JANELA_H            EQU 416         ; Escala 2x na tela

    SUPORTE_TERMINAL    EQU -11
    SUPORTE_ENTRADA     EQU -10
    velocidade          EQU -1
    TEMPO_PORTAL_REQ    EQU 10
    ALTURA_PULO         EQU 3

    ; Paleta ARGB (00000000h = Transparente no draw_sprite)
    C_TR  EQU 00000000h ; Transparente (Color Key)
    C_BG  EQU 001A2238h ; Fundo azul-ardósia escuro
    C_OL  EQU 00101018h ; Contorno escuro (não colide com Color Key)
    C_P1  EQU 002979FFh ; Azul Personagem 1
    C_P1L EQU 0082B1FFh ; Azul claro Personagem 1
    C_P2  EQU 00FF7043h ; Laranja Personagem 2
    C_P2L EQU 00FFAB91h ; Laranja claro Personagem 2
    C_SK  EQU 00FFCC99h ; Pele
    C_BT  EQU 006D4C41h ; Marrom bota/madeira
    C_ST  EQU 00546E7Ah ; Pedra parede
    C_STL EQU 0078909Ch ; Luz pedra
    C_STD EQU 0037474Fh ; Sombra pedra / metal escuro
    C_SPK EQU 00CFD8DCh ; Metal espinho
    C_SPR EQU 00FF1744h ; Vermelho (espinho, tiro, botão 1)
    C_C1  EQU 0000E5FFh ; Ciano (portal 1, flecha)
    C_C1L EQU 00B2EBF2h ; Ciano claro
    C_C2  EQU 00FF9100h ; Laranja (portal 2)
    C_C2L EQU 00FFE082h ; Laranja claro
    C_GD  EQU 00FFD700h ; Ouro moeda
    C_GDL EQU 00FFF59Dh ; Brilho moeda
    C_GDB EQU 00B8860Bh ; Borda moeda
    C_SH  EQU 0000E676h ; Verde escudo
    C_SHL EQU 00B9F6CAh ; Brilho escudo
    C_B2  EQU 00AA00FFh ; Roxo (botão/porta 2)
    C_B2L EQU 00EA80FCh ; Roxo claro

.data
    ; Variáveis globais usadas pela draw_sprite
    scr_w               DWORD SCR_W_CONST
    scr_h               DWORD SCR_H_CONST
    frameBuffer         DWORD TOTAL_PIXELS dup(C_BG)
    fb_ptr              DWORD OFFSET frameBuffer

    ; Controle da Janela Win32
    nomeClasseJanela    db "TheoVersoClasse", 0
    tituloJanela        db "Theo Verso - Moedas: 00 | Theo-Coin: 000 | [4] Menu Fases", 0
    hInstance           DWORD 0
    hWnd                DWORD 0
    hdcAtual            DWORD 0
    janelaCriada        DWORD 0
    janelaFechada       DWORD 0
    wc                  WNDCLASSEXA <>
    msg                 WINMSG <>
    rectJanela          RECT <0, 0, JANELA_W, JANELA_H>

    ; Cabeçalho DIB Top-Down (biHeight negativo coloca (0,0) no topo esquerdo)
    bmi                 BITMAPINFOHEADER <40, SCR_W_CONST, -SCR_H_CONST, 1, 32, 0, 0, 0, 0, 0, 0>

    ; Arquivos e Mapas
    nomeFase1           db "fase1.txt", 0
    nomeFase2           db "fase2.txt", 0
    nomeFase3           db "fase3.txt", 0
    nomeFase4           db "fase4.txt", 0
    nomeFase5           db "fase5.txt", 0
    hArquivo            DWORD ?
    bytesLidos          DWORD ?

    mapaBuffer          db 1024 dup(0)
    mapa                db 377 dup(0)
    mapaOriginal        db 377 dup(0)

    limparTela          db 27, "[2J", 27, "[H", 0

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
                        db "  4- Fase 4", 13, 10
                        db "  5- Fase 5", 13, 10
                        db "  6- Voltar ao menu inicial", 13, 10, 0
    tamTextoFases       EQU $ - textoFases - 1

    promptFase          db 13, 10, "  () Escolha o numero desejado:  () ", 0
    tamPromptFase       EQU $ - promptFase - 1

    moedasColetadas     DWORD 0
    pontuacaoTotal      DWORD 0
    frasePontuacao      db "Theo-Coin: "
    pontuacaoStr        db "000", 13, 10
    quebra_de_linha     db 13, 10
    fraseErro1          db "Essa não tem... escolha outraa!", 10

    hConsole            DWORD ?
    bytesEscritos       DWORD ?
    hEntrada            DWORD ?
    selecaoBuffer       db 4 dup(0)
    bytesLidosConsole   DWORD ?

    personagem1_x       DWORD ?
    personagem1_y       DWORD ?
    personagem2_x       DWORD ?
    personagem2_y       DWORD ?

    flecha_x            DWORD ?
    flecha_y            DWORD ?

    hbescudo_x          DWORD 0
    hbescudo_y          DWORD 0
    estadoEscudo        DWORD 0

    habilidadeArco      DWORD 0
    habilidadeEscudo    DWORD 0
    habilidadeDash      DWORD 0

    reset1_x            DWORD ?
    reset1_y            DWORD ?
    reset2_x            DWORD ?
    reset2_y            DWORD ?

    linha               DWORD ?
    coluna              DWORD ?
    pixelX              DWORD ?
    pixelY              DWORD ?
    noAR                DWORD 0
    contPulo            DWORD 0
    noAR2               DWORD 0
    contPulo2           DWORD 0

    escudoAtivo         DWORD 0
    escudoeAtivo        DWORD 0
    escudodAtivo        DWORD 0
    flechaAtiva         DWORD 0

    temPortal1          DWORD 0
    temPortal2          DWORD 0
    tempoPortal1        DWORD 0
    tempoPortal2        DWORD 0

    porta1Aberta        DWORD 0
    porta2Aberta        DWORD 0

    temAtirador_e       DWORD 0
    atirador_x_e        DWORD 0
    atirador_y_e        DWORD 0
    tiroAtivo_e         DWORD 0
    tiro_x_e            DWORD 0
    tiro_y_e            DWORD 0

    temAtirador_d       DWORD 0
    atirador_x_d        DWORD 0
    atirador_y_d        DWORD 0
    tiroAtivo_d         DWORD 0
    tiro_x_d            DWORD 0
    tiro_y_d            DWORD 0

    temAtirador_u       DWORD 0
    atirador_x_u        DWORD 0
    atirador_y_u        DWORD 0
    tiroAtivo_u         DWORD 0
    tiro_x_u            DWORD 0
    tiro_y_u            DWORD 0

    ; ==========================================================================
    ; SPRITES 16x16 (Byte 0 = Largura, Byte 1 = Altura, Byte 2+ = 256 DWORDs ARGB)
    ; ==========================================================================
    sprParede LABEL BYTE
        db 16, 16
        DWORD C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL
        DWORD C_STL, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD
        DWORD C_STL, C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_STD, C_ST,  C_ST,  C_ST,  C_STD
        DWORD C_STL, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

    sprArmadilha LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_SPR, C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_SPR, C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR
        DWORD C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR
        DWORD C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR,  C_SPK, C_SPK, C_SPK, C_TR,  C_TR
        DWORD C_SPK, C_SPK, C_SPK, C_SPK, C_SPK, C_TR,  C_SPK, C_SPK, C_SPK, C_SPK, C_TR,  C_SPK, C_SPK, C_SPK, C_SPK, C_TR
        DWORD C_SPK, C_SPK, C_SPK, C_SPK, C_SPK, C_TR,  C_SPK, C_SPK, C_SPK, C_SPK, C_TR,  C_SPK, C_SPK, C_SPK, C_SPK, C_TR
        DWORD C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD
        DWORD C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

    sprPlayer1 LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_P1L, C_P1L, C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_OL,  C_SK,  C_SK,  C_OL,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_P1,  C_P1,  C_P1L, C_P1L, C_P1,  C_P1,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_P1,  C_P1,  C_P1L, C_P1L, C_P1,  C_P1,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_P1,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_BT,  C_BT,  C_TR,  C_TR,  C_BT,  C_BT,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_BT,  C_BT,  C_BT,  C_TR,  C_TR,  C_BT,  C_BT,  C_BT,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_TR

    sprPlayer2 LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_P2L, C_P2L, C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_OL,  C_SK,  C_SK,  C_OL,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_P2,  C_P2,  C_P2L, C_P2L, C_P2,  C_P2,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_OL,  C_SK,  C_SK,  C_P2,  C_P2,  C_P2L, C_P2L, C_P2,  C_P2,  C_SK,  C_SK,  C_OL,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_P2,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_BT,  C_BT,  C_TR,  C_TR,  C_BT,  C_BT,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_BT,  C_BT,  C_BT,  C_TR,  C_TR,  C_BT,  C_BT,  C_BT,  C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_TR

    sprPortal1 LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_C1,  C_C1,  C_C1L, C_C1L, C_C1L, C_C1L, C_C1L, C_C1L, C_C1L, C_C1L, C_C1,  C_C1,  C_TR,  C_TR
        DWORD C_TR,  C_C1,  C_C1L, C_C1L, C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1L, C_C1L, C_C1,  C_TR
        DWORD C_TR,  C_C1,  C_C1L, C_C1,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_C1,  C_C1L, C_C1,  C_TR
        DWORD C_C1,  C_C1L, C_C1,  C_OL,  C_OL,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_OL,  C_OL,  C_C1,  C_C1L, C_C1
        DWORD C_C1,  C_C1L, C_C1,  C_OL,  C_C1,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_C1,  C_OL,  C_C1,  C_C1L, C_C1
        DWORD C_C1,  C_C1L, C_C1,  C_OL,  C_C1,  C_OL,  C_C1L, C_C1L, C_C1L, C_C1L, C_OL,  C_C1,  C_OL,  C_C1,  C_C1L, C_C1
        DWORD C_C1,  C_C1L, C_C1,  C_OL,  C_C1,  C_OL,  C_C1L, C_OL,  C_OL,  C_C1L, C_OL,  C_C1,  C_OL,  C_C1,  C_C1L, C_C1
        DWORD C_C1,  C_C1L, C_C1,  C_OL,  C_C1,  C_OL,  C_C1L, C_OL,  C_OL,  C_C1L, C_OL,  C_C1,  C_OL,  C_C1,  C_C1L, C_C1
        DWORD C_C1,  C_C1L, C_C1,  C_OL,  C_C1,  C_OL,  C_C1L, C_C1L, C_C1L, C_C1L, C_OL,  C_C1,  C_OL,  C_C1,  C_C1L, C_C1
        DWORD C_C1,  C_C1L, C_C1,  C_OL,  C_C1,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_C1,  C_OL,  C_C1,  C_C1L, C_C1
        DWORD C_C1,  C_C1L, C_C1,  C_OL,  C_OL,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_OL,  C_OL,  C_C1,  C_C1L, C_C1
        DWORD C_TR,  C_C1,  C_C1L, C_C1,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_C1,  C_C1L, C_C1,  C_TR
        DWORD C_TR,  C_C1,  C_C1L, C_C1L, C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1L, C_C1L, C_C1,  C_TR
        DWORD C_TR,  C_TR,  C_C1,  C_C1,  C_C1L, C_C1L, C_C1L, C_C1L, C_C1L, C_C1L, C_C1L, C_C1L, C_C1,  C_C1,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_C1,  C_TR,  C_TR,  C_TR,  C_TR

    sprPortal2 LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_C2,  C_C2,  C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2,  C_C2,  C_TR,  C_TR
        DWORD C_TR,  C_C2,  C_C2L, C_C2L, C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2L, C_C2L, C_C2,  C_TR
        DWORD C_TR,  C_C2,  C_C2L, C_C2,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_C2,  C_C2L, C_C2,  C_TR
        DWORD C_C2,  C_C2L, C_C2,  C_OL,  C_OL,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_OL,  C_OL,  C_C2,  C_C2L, C_C2
        DWORD C_C2,  C_C2L, C_C2,  C_OL,  C_C2,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_C2,  C_OL,  C_C2,  C_C2L, C_C2
        DWORD C_C2,  C_C2L, C_C2,  C_OL,  C_C2,  C_OL,  C_C2L, C_C2L, C_C2L, C_C2L, C_OL,  C_C2,  C_OL,  C_C2,  C_C2L, C_C2
        DWORD C_C2,  C_C2L, C_C2,  C_OL,  C_C2,  C_OL,  C_C2L, C_OL,  C_OL,  C_C2L, C_OL,  C_C2,  C_OL,  C_C2,  C_C2L, C_C2
        DWORD C_C2,  C_C2L, C_C2,  C_OL,  C_C2,  C_OL,  C_C2L, C_OL,  C_OL,  C_C2L, C_OL,  C_C2,  C_OL,  C_C2,  C_C2L, C_C2
        DWORD C_C2,  C_C2L, C_C2,  C_OL,  C_C2,  C_OL,  C_C2L, C_C2L, C_C2L, C_C2L, C_OL,  C_C2,  C_OL,  C_C2,  C_C2L, C_C2
        DWORD C_C2,  C_C2L, C_C2,  C_OL,  C_C2,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_C2,  C_OL,  C_C2,  C_C2L, C_C2
        DWORD C_C2,  C_C2L, C_C2,  C_OL,  C_OL,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_OL,  C_OL,  C_C2,  C_C2L, C_C2
        DWORD C_TR,  C_C2,  C_C2L, C_C2,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_C2,  C_C2L, C_C2,  C_TR
        DWORD C_TR,  C_C2,  C_C2L, C_C2L, C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2L, C_C2L, C_C2,  C_TR
        DWORD C_TR,  C_TR,  C_C2,  C_C2,  C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2,  C_C2,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_C2,  C_TR,  C_TR,  C_TR,  C_TR

    sprMoeda LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GD,  C_GD,  C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GDL, C_GDL, C_GD,  C_GD,  C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GDL, C_GD,  C_GDB, C_GDB, C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GDL, C_GD,  C_GDB, C_GDB, C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GD,  C_GD,  C_GDB, C_GDB, C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GD,  C_GD,  C_GDB, C_GDB, C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GD,  C_GD,  C_GDB, C_GDB, C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GD,  C_GD,  C_GD,  C_GD,  C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_GDB, C_GD,  C_GD,  C_GD,  C_GD,  C_GDB, C_OL,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR

    sprAtiradorE LABEL BYTE
        db 16, 16
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_SPR, C_C2L, C_C2L, C_SPR, C_OL,  C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_SPR, C_C2L, C_C2L, C_SPR, C_OL,  C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_SPR, C_C2L, C_C2L, C_SPR, C_OL,  C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_SPR, C_C2L, C_C2L, C_SPR, C_OL,  C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

    sprAtiradorD LABEL BYTE
        db 16, 16
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_STL, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_OL,  C_SPR, C_C2L, C_C2L, C_SPR
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_OL,  C_SPR, C_C2L, C_C2L, C_SPR
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_OL,  C_SPR, C_C2L, C_C2L, C_SPR
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_OL,  C_SPR, C_C2L, C_C2L, C_SPR
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

    sprAtiradorU LABEL BYTE
        db 16, 16
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_STL, C_STL, C_STL, C_OL,  C_SPR, C_C2L, C_C2L, C_C2L, C_C2L, C_SPR, C_OL,  C_STL, C_STL, C_STL, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_OL,  C_SPR, C_C2L, C_C2L, C_C2L, C_C2L, C_SPR, C_OL,  C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_SPR, C_SPR, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_ST,  C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

    sprTiro LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_SPR, C_SPR, C_SPR, C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_SPR, C_C2L, C_C2L, C_SPR, C_SPR, C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_SPR, C_C2L, C_GDL, C_GDL, C_C2L, C_SPR, C_SPR, C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_C2L, C_GDL, C_GDL, C_GDL, C_GDL, C_C2L, C_SPR, C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_C2L, C_GDL, C_GDL, C_GDL, C_GDL, C_C2L, C_SPR, C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_SPR, C_C2L, C_GDL, C_GDL, C_C2L, C_SPR, C_SPR, C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_SPR, C_C2L, C_C2L, C_SPR, C_SPR, C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_SPR, C_SPR, C_SPR, C_SPR, C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR

    sprFlecha LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_C1,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_C1,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_C1,  C_C1L, C_C1,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_C1,  C_C1L, C_C1,  C_TR,  C_TR
        DWORD C_TR,  C_C1,  C_C1L, C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_C1L, C_C1,  C_TR
        DWORD C_TR,  C_C1,  C_C1L, C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_BT,  C_C1L, C_C1,  C_TR
        DWORD C_TR,  C_TR,  C_C1,  C_C1L, C_C1,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_C1,  C_C1L, C_C1,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_C1,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_C1,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR

    sprEscudo LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_OL,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_OL
        DWORD C_OL,  C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_OL
        DWORD C_OL,  C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_SHL, C_OL
        DWORD C_OL,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_SH,  C_OL
        DWORD C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR

    sprEscudoE LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR
        DWORD C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR

    sprEscudoD LABEL BYTE
        db 16, 16
        DWORD C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_OL,  C_SH,  C_SHL, C_SHL, C_SH,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR
        DWORD C_TR,  C_TR,  C_OL,  C_OL,  C_OL,  C_OL,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR,  C_TR

    sprBotao1 LABEL BYTE
        db 16, 16
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_SPR, C_C2L, C_C2L, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_SPR, C_C2L, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

    sprPorta1 LABEL BYTE
        db 16, 16
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL,  C_OL,  C_OL,  C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL,  C_GDL, C_GDL, C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL,  C_GDL, C_GDL, C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL,  C_OL,  C_OL,  C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_C2L, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_SPR, C_OL,  C_SPR, C_SPR, C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

    sprBotao2 LABEL BYTE
        db 16, 16
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_B2,  C_B2L, C_B2L, C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_B2,  C_B2L, C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_STD, C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

    sprPorta2 LABEL BYTE
        db 16, 16
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2L, C_B2L, C_B2L, C_B2L, C_B2L, C_B2L, C_B2L, C_B2L, C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL,  C_OL,  C_OL,  C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL,  C_GDL, C_GDL, C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL,  C_GDL, C_GDL, C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL,  C_OL,  C_OL,  C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2L, C_B2L, C_B2L, C_B2L, C_B2L, C_B2L, C_B2L, C_B2L, C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_B2,  C_OL,  C_B2,  C_B2,  C_OL
        DWORD C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL,  C_OL

.code

; ==============================================================================
; Função: draw_sprite (Adaptada fielmente do código enviado para sintaxe MASM)
; ==============================================================================
draw_sprite PROC C, posX:DWORD, posY:DWORD, pSprite:PTR BYTE
    pushad

    mov eax, posX               ; eax = X
    mov ebx, posY               ; ebx = Y
    mov esi, pSprite            ; esi = Ponteiro do Sprite

    xor ecx, ecx
    mov cl, byte ptr [esi]      ; cl = Largura (Byte 0)

    xor edx, edx
    mov dl, byte ptr [esi+1]    ; dl = Altura (Byte 1)

    add esi, 2                  ; Pula os 2 bytes de cabeçalho

    test ecx, ecx
    jz fim_desenho_spr
    test edx, edx
    jz fim_desenho_spr

    ; Endereço = fb_ptr + (Y * scr_w + X) * 4
    mov edi, fb_ptr
    imul ebx, scr_w
    add ebx, eax
    shl ebx, 2
    add edi, ebx

loop_linha_spr:
    push ecx
    push edi

loop_coluna_spr:
    mov eax, dword ptr [esi]
    cmp eax, 00000000h          ; Color Keying (transparência)
    je pula_pixel_spr

    mov dword ptr [edi], eax

pula_pixel_spr:
    add esi, 4
    add edi, 4
    dec ecx
    jnz loop_coluna_spr

    pop edi
    mov eax, scr_w
    shl eax, 2
    add edi, eax

    pop ecx
    dec edx
    jnz loop_linha_spr

fim_desenho_spr:
    popad
    ret
draw_sprite ENDP

; ==============================================================================
; Procedimento da Janela Win32 (mantém a janela responsiva e trata o botão X)
; ==============================================================================
WndProc PROC hWndParam:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD
    cmp uMsg, 0010h             ; WM_CLOSE
    je fecharJanela
    cmp uMsg, 0002h             ; WM_DESTROY
    je encerrarApp

    INVOKE DefWindowProcA, hWndParam, uMsg, wParam, lParam
    ret

fecharJanela:
    mov janelaFechada, 1
    xor eax, eax
    ret

encerrarApp:
    INVOKE ExitProcess, 0
WndProc ENDP

; ==============================================================================
; Inicializa e exibe a janela gráfica (cria na 1ª fase, reexibe nas próximas)
; ==============================================================================
AbrirJanelaJogo PROC
    mov janelaFechada, 0
    cmp janelaCriada, 1
    je jaCriada

    INVOKE GetModuleHandleA, 0
    mov hInstance, eax

    mov wc.cbSize, SIZEOF WNDCLASSEXA
    mov wc.style, 0003h         ; CS_HREDRAW | CS_VREDRAW
    mov wc.lpfnWndProc, OFFSET WndProc
    mov wc.cbClsExtra, 0
    mov wc.cbWndExtra, 0
    mov eax, hInstance
    mov wc.hInstance, eax
    mov wc.hIcon, 0
    INVOKE LoadCursorA, 0, 32512 ; IDC_ARROW
    mov wc.hCursor, eax
    mov wc.hbrBackground, 0
    mov wc.lpszMenuName, 0
    mov wc.lpszClassName, OFFSET nomeClasseJanela
    mov wc.hIconSm, 0

    INVOKE RegisterClassExA, ADDR wc

    ; Ajusta a borda para que a área útil tenha exatamente JANELA_W x JANELA_H
    mov rectJanela.left, 0
    mov rectJanela.top, 0
    mov rectJanela.right, JANELA_W
    mov rectJanela.bottom, JANELA_H
    INVOKE AdjustWindowRect, ADDR rectJanela, 00CA0000h, 0 ; WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX

    mov eax, rectJanela.right
    sub eax, rectJanela.left
    mov ebx, rectJanela.bottom
    sub ebx, rectJanela.top

    INVOKE CreateWindowExA, 0, ADDR nomeClasseJanela, ADDR tituloJanela, 00CA0000h, 80, 80, eax, ebx, 0, 0, hInstance, 0
    mov hWnd, eax
    mov janelaCriada, 1

jaCriada:
    INVOKE ShowWindow, hWnd, 5  ; SW_SHOW
    INVOKE UpdateWindow, hWnd
    ret
AbrirJanelaJogo ENDP

; ==============================================================================
; Limpa o Framebuffer com a cor de fundo antes de desenhar o frame
; ==============================================================================
LimparFramebuffer PROC
    mov edi, fb_ptr
    mov ecx, TOTAL_PIXELS
    mov eax, C_BG
    rep stosd
    ret
LimparFramebuffer ENDP

; ==============================================================================
; Transfere o Framebuffer (RAM) para a Janela e processa eventos do Windows
; ==============================================================================
AtualizarTela PROC
    ; Atualiza moedas e pontuação na barra de título da janela
    mov eax, moedasColetadas
    xor edx, edx
    mov ebx, 10
    div ebx
    add al, '0'
    mov tituloJanela[21], al
    add dl, '0'
    mov tituloJanela[22], dl

    mov eax, pontuacaoTotal
    xor edx, edx
    mov ebx, 100
    div ebx
    add al, '0'
    mov tituloJanela[37], al
    mov eax, edx
    xor edx, edx
    mov ebx, 10
    div ebx
    add al, '0'
    mov tituloJanela[38], al
    add dl, '0'
    mov tituloJanela[39], dl

    INVOKE SetWindowTextA, hWnd, ADDR tituloJanela

    ; Desenha o framebuffer na janela (com stretch 2x)
    INVOKE GetDC, hWnd
    mov hdcAtual, eax
    INVOKE StretchDIBits, hdcAtual, 0, 0, JANELA_W, JANELA_H, 0, 0, SCR_W_CONST, SCR_H_CONST, fb_ptr, ADDR bmi, 0, 00CC0020h
    INVOKE ReleaseDC, hWnd, hdcAtual

    ; Processa fila de mensagens do Windows para não travar a janela
loopMsgs:
    INVOKE PeekMessageA, ADDR msg, 0, 0, 0, 1 ; PM_REMOVE
    test eax, eax
    jz fimMsgs
    INVOKE TranslateMessage, ADDR msg
    INVOKE DispatchMessageA, ADDR msg
    jmp loopMsgs

fimMsgs:
    ret
AtualizarTela ENDP

; ==============================================================================
; Menus do Terminal (permanecem no console)
; ==============================================================================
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

; ==============================================================================
; Loop Principal
; ==============================================================================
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
    mov noAR, 0
    mov noAR2, 0
    mov flechaAtiva, 0
    mov escudoAtivo, 0
    mov escudoeAtivo, 0
    mov escudodAtivo, 0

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
    je fase4

    cmp selecaoBuffer, '5'
    je fase5

    cmp selecaoBuffer, '6'
    je voltarMenuInicial

    INVOKE WriteConsoleA, hConsole, ADDR fraseErro1, SIZEOF fraseErro1, ADDR bytesEscritos, 0
    INVOKE Sleep, 1000
    jmp escolha

voltarMenuInicial:
    call MenuInicial
    jmp escolha

fase1:
    mov habilidadeArco, 1
    mov habilidadeEscudo, 1
    mov edx, OFFSET nomeFase1
    jmp montarMapa

fase2:
    mov habilidadeArco, 1
    mov habilidadeEscudo, 1
    mov edx, OFFSET nomeFase2
    jmp montarMapa

fase3:
    mov habilidadeArco, 0
    mov habilidadeEscudo, 0
    mov habilidadeDash, 1
    mov edx, OFFSET nomeFase3
    jmp montarMapa

fase4:
    mov habilidadeArco, 1
    mov habilidadeEscudo, 1
    mov edx, OFFSET nomeFase4
    jmp montarMapa

fase5:
    mov habilidadeArco, 1
    mov habilidadeEscudo, 1
    mov edx, OFFSET nomeFase5
    jmp montarMapa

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
    jne salvaTileParser
    mov eax, edi
    xor edx, edx
    mov ebx, LARGURA_MAPA
    div ebx
    mov personagem2_y, eax
    mov personagem2_x, edx
    mov reset2_y, eax
    mov reset2_x, edx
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
    call AbrirJanelaJogo

loopJogo:
    cmp janelaFechada, 1
    je voltaParaEscolha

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
                jz Dashe1
                
                INVOKE GetAsyncKeyState, 28h
                and eax, 8000h
                jnz Dashe1

                mov eax, personagem2_y
                mov ebx, LARGURA_MAPA
                mul ebx
                mov ebx, personagem2_x
                sub ebx, 1
                add eax, ebx
                mov bl, byte ptr [mapa + eax]
                cmp bl, '#'
                je Dashe1
                cmp bl, '>'
                je Dashe1
                cmp bl, '<'
                je Dashe1
                cmp bl, 'v'
                je Dashe1
                cmp bl, 'b'
                je Dashe1
                cmp bl, 'B'
                je Dashe1
                cmp bl, 'p'
                je Dashe1
                cmp bl, 'P'
                je Dashe1
                dec personagem2_x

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
    jne ChecaAliado1

    mov eax, flecha_y
    cmp eax, hbescudo_y
    jne ChecaAliado1

    mov eax, flecha_x
    inc eax
    cmp eax, hbescudo_x
    je desativacao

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
    jmp Atiradore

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
    je desativacao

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
    cmp habilidadeEscudo, 0
    je gravidade

    mov escudoAtivo, 0
    mov escudoeAtivo, 0
    mov escudodAtivo, 0

    INVOKE GetAsyncKeyState, 28h
    and eax, 8000h
    jnz checaDirecaoEscudo1

    mov estadoEscudo, 0
    jmp gravidade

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

    jmp gravidade

EscudoPlataforma:
    mov eax, personagem2_y
    cmp eax, 0
    je sem_escudo
    dec eax
    mov hbescudo_y, eax

    mov escudoAtivo, 1
    mov eax, personagem2_x
    mov hbescudo_x, eax
    jmp gravidade

sem_escudo:
    mov escudoAtivo, 0
    jmp gravidade

EscudoeBlock:
    mov eax, personagem2_x
    cmp eax, 0
    je sem_escudoe
    dec eax
    mov hbescudo_x, eax

    mov escudoeAtivo, 1
    mov eax, personagem2_y
    mov hbescudo_y, eax
    jmp gravidade

sem_escudoe:
    mov escudoeAtivo, 0
    jmp gravidade

EscudodBlock:
    mov eax, personagem2_x
    cmp eax, LARGURA_MAPA - 1
    jge sem_escudod
    inc eax
    mov hbescudo_x, eax

    mov escudodAtivo, 1
    mov eax, personagem2_y
    mov hbescudo_y, eax
    jmp gravidade

sem_escudod:
    mov escudodAtivo, 0
    jmp gravidade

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
    je chao

cair:
    inc personagem1_y
    jmp gravidade2

chao:
    mov noAR, 0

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
    jmp pulo

chao2:
    mov noAR2, 0

pulo:
    cmp noAR, 0
    jne pulo2

    INVOKE GetAsyncKeyState, 57h
    and eax, 8000h
    jz pulo2

    INVOKE GetAsyncKeyState, 53h
    and eax, 8000h
    jnz pulo2

    mov contPulo, 0
loopPulo:
    mov eax, personagem1_y
    sub eax, 1
    mov ebx, LARGURA_MAPA
    mul ebx
    add eax, personagem1_x
    mov bl, byte ptr [mapa + eax]
    cmp bl, '#'
    je pulo2
    cmp bl, '>'
    je pulo2
    cmp bl, '<'
    je pulo2
    cmp bl, 'v'
    je pulo2
    cmp bl, 'b'
    je pulo2
    cmp bl, 'B'
    je pulo2
    cmp bl, 'p'
    je pulo2
    cmp bl, 'P'
    je pulo2

    cmp contPulo, 3
    je pulo2

    mov noAR, 1
    mov ebx, velocidade
    add personagem1_y, ebx
    inc contPulo
    jmp loopPulo

pulo2:
    cmp noAR2, 0
    jne checaMoeda

    INVOKE GetAsyncKeyState, 26h
    and eax, 8000h
    jz checaMoeda

    INVOKE GetAsyncKeyState, 28h
    and eax, 8000h
    jnz checaMoeda

    mov contPulo2, 0
loopPulo2:
    mov eax, personagem2_y
    sub eax, 1
    mov ebx, LARGURA_MAPA
    mul ebx
    add eax, personagem2_x
    mov bl, byte ptr [mapa + eax]
    cmp bl, '#'
    je checaMoeda
    cmp bl, '>'
    je checaMoeda
    cmp bl, '<'
    je checaMoeda
    cmp bl, 'v'
    je checaMoeda
    cmp bl, 'b'
    je checaMoeda
    cmp bl, 'B'
    je checaMoeda
    cmp bl, 'p'
    je checaMoeda
    cmp bl, 'P'
    je checaMoeda

    cmp contPulo2, 3
    je checaMoeda

    mov noAR2, 1
    mov ebx, velocidade
    add personagem2_y, ebx
    inc contPulo2
    jmp loopPulo2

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
    jne checaArmadilha2
    mov eax, personagem1_x
    cmp eax, tiro_x_u
    jne checaArmadilha2
    mov eax, personagem1_y
    cmp eax, tiro_y_u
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
    jne checaPlayer1Portal
    mov eax, personagem2_x
    cmp eax, tiro_x_u
    jne checaPlayer1Portal
    mov eax, personagem2_y
    cmp eax, tiro_y_u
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
    cmp hWnd, 0
    je irParaEscolha
    INVOKE ShowWindow, hWnd, 0  ; SW_HIDE (oculta janela e devolve foco ao terminal)
irParaEscolha:
    jmp escolha

; ==============================================================================
; Renderização Gráfica via Framebuffer + draw_sprite
; ==============================================================================
desenho:
    call LimparFramebuffer

    ; 1. Desenha todos os tiles estáticos da matriz mapa
    mov linha, 0
loopLinhas:
    mov coluna, 0
loopColunas:
    mov eax, linha
    mov ebx, LARGURA_MAPA
    mul ebx
    add eax, coluna
    mov cl, byte ptr [mapa + eax]

    cmp cl, ' '
    je proximoTile

    ; Converte coordenada da grade (coluna, linha) para pixels (* 16)
    mov eax, coluna
    shl eax, 4
    mov pixelX, eax

    mov eax, linha
    shl eax, 4
    mov pixelY, eax

    cmp cl, '#'
    je desenhaParede
    cmp cl, '^'
    je desenhaArmadilha
    cmp cl, 'O'
    je desenhaPortal1
    cmp cl, '0'
    je desenhaPortal2
    cmp cl, '>'
    je desenhaAtiradore
    cmp cl, '<'
    je desenhaAtiradord
    cmp cl, 'v'
    je desenhaAtiradoru
    cmp cl, '$'
    je desenhaMoeda
    cmp cl, 'b'
    je desenhaBotao1
    cmp cl, 'B'
    je desenhaPorta1
    cmp cl, 'p'
    je desenhaBotao2
    cmp cl, 'P'
    je desenhaPorta2
    jmp proximoTile

desenhaParede:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprParede
    jmp proximoTile
desenhaArmadilha:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprArmadilha
    jmp proximoTile
desenhaPortal1:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprPortal1
    jmp proximoTile
desenhaPortal2:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprPortal2
    jmp proximoTile
desenhaAtiradore:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprAtiradorE
    jmp proximoTile
desenhaAtiradord:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprAtiradorD
    jmp proximoTile
desenhaAtiradoru:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprAtiradorU
    jmp proximoTile
desenhaMoeda:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprMoeda
    jmp proximoTile
desenhaBotao1:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprBotao1
    jmp proximoTile
desenhaPorta1:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprPorta1
    jmp proximoTile
desenhaBotao2:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprBotao2
    jmp proximoTile
desenhaPorta2:
    INVOKE draw_sprite, pixelX, pixelY, ADDR sprPorta2

proximoTile:
    inc coluna
    cmp coluna, LARGURA_MAPA
    jl loopColunas

    inc linha
    cmp linha, ALTURA_MAPA
    jl loopLinhas

    ; 2. Desenha entidades dinâmicas por cima do cenário (aproveitando transparência)
    mov eax, personagem1_x
    shl eax, 4
    mov ebx, personagem1_y
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprPlayer1

    mov eax, personagem2_x
    shl eax, 4
    mov ebx, personagem2_y
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprPlayer2

    ; Escudo superior (-)
    cmp escudoAtivo, 1
    jne checaDesenhoEscudoE
    mov eax, hbescudo_x
    shl eax, 4
    mov ebx, hbescudo_y
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprEscudo

checaDesenhoEscudoE:
    cmp escudoeAtivo, 1
    jne checaDesenhoEscudoD
    mov eax, hbescudo_x
    shl eax, 4
    mov ebx, hbescudo_y
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprEscudoE

checaDesenhoEscudoD:
    cmp escudodAtivo, 1
    jne checaDesenhoFlecha
    mov eax, hbescudo_x
    shl eax, 4
    mov ebx, hbescudo_y
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprEscudoD

checaDesenhoFlecha:
    cmp flechaAtiva, 0
    je checaDesenhoTiroE
    mov eax, flecha_x
    shl eax, 4
    mov ebx, flecha_y
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprFlecha

checaDesenhoTiroE:
    cmp tiroAtivo_e, 1
    jne checaDesenhoTiroD
    mov eax, tiro_x_e
    shl eax, 4
    mov ebx, tiro_y_e
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprTiro

checaDesenhoTiroD:
    cmp tiroAtivo_d, 1
    jne checaDesenhoTiroU
    mov eax, tiro_x_d
    shl eax, 4
    mov ebx, tiro_y_d
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprTiro

checaDesenhoTiroU:
    cmp tiroAtivo_u, 1
    jne finalizaFrame
    mov eax, tiro_x_u
    shl eax, 4
    mov ebx, tiro_y_u
    shl ebx, 4
    INVOKE draw_sprite, eax, ebx, ADDR sprTiro

finalizaFrame:
    call AtualizarTela
    INVOKE Sleep, 120
    jmp loopJogo

    INVOKE ExitProcess, 0
main ENDP

END main
