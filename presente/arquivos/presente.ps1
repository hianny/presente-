# ==============================================================================
# presente.ps1
#
# LÓGICA GERAL
#   Mostra um presente animado no centro do monitor principal, nesta ordem:
#     1. A caixa de presente aparece e balança.
#     2. A tampa abre e o gato sai de dentro.
#     3. Enquanto ele sai, voam confetes atrás e surge a mensagem amarela
#        (na frente dos confetes e atrás do gato).
#     4. O gato dá o beijo uma vez, a cena espera um pouco e some sozinha.
#   Clicar no presente ou apertar Esc fecha antes do fim.
#
# COMO FUNCIONA
#   Usa WPF, que já vem no Windows: permite janela transparente, desenhos
#   vetoriais e animações. O cenário fica no XAML (parecido com HTML) e o
#   PowerShell só diz o que se move, quando e por quanto tempo.
#   Tudo é lido desta pasta (gato.gif e mensagem.txt), sem usar internet.
#
# CAMADAS (de trás para a frente)
#   confetes > mensagem > fundo da caixa > gato > frente da caixa > tampa
#
# OBS.: os textos dentro do código não têm acento de propósito, para funcionar
# em qualquer codificação. A mensagem do mensagem.txt pode ter acentos.
# ==============================================================================

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Drawing

# ---------------------------- CONFIGURAÇÃO -----------------------------------
$ArquivoGif      = Join-Path $PSScriptRoot 'gato.gif'
$ArquivoMensagem = Join-Path $PSScriptRoot 'mensagem.txt'
$FracaoDaTela    = 0.55   # o presente ocupa 55% da altura da tela
$QtdConfetes     = 110

# Quadros do GIF: o de descanso é a pose parada. O beijo vai dele até o último
# escolhido (os quadros seguintes são só uma mancha preta, por isso ficam fora).
$QuadroDescanso  = 5
$QuadroFinal     = 46

# Roteiro: segundo em que cada cena começa.
$TempoTampa      = 2.0
$TempoGato       = 2.4
$TempoMensagem   = 3.0
$TempoBeijo      = 3.7
$TempoFim        = 10.0

# ------------------------------- CENÁRIO --------------------------------------
# Palco de 900x900 "pontos"; o Viewbox ajusta tudo junto ao tamanho da janela.
[xml]$Cenario = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        ResizeMode="NoResize" Topmost="True" ShowInTaskbar="False"
        WindowStartupLocation="Manual" Title="Presente">
  <Viewbox>
    <Canvas x:Name="Palco" Width="900" Height="900">

      <Canvas x:Name="Confetes"/>

      <!-- O contorno escuro deixa o amarelo legivel em qualquer papel de parede -->
      <Path x:Name="Mensagem" Fill="#FFD91A" Stroke="#4A2500" StrokeThickness="12"
            StrokeLineJoin="Round" Opacity="0"/>
      <Path x:Name="MensagemFrente" Fill="#FFD91A" Opacity="0"/>

      <Canvas x:Name="Presente" Width="900" Height="900" RenderTransformOrigin="0.5,0.93">
        <Canvas.RenderTransform>
          <TransformGroup>
            <ScaleTransform x:Name="EscalaCaixa" ScaleX="0" ScaleY="0"/>
            <RotateTransform x:Name="GiroCaixa"/>
          </TransformGroup>
        </Canvas.RenderTransform>

        <!-- Parte de dentro da caixa -->
        <Polygon Points="290,562 318,536 582,536 610,562" Fill="#6E0F1F"/>

        <!-- Gato: o recorte impede que ele apareca por baixo da caixa -->
        <Canvas Width="900" Height="900" Clip="M0,-200 H900 V700 H0 Z">
          <Grid x:Name="Gato" Width="320" Height="320" Canvas.Left="290" Canvas.Top="575">
            <Grid.OpacityMask>
              <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                <GradientStop Color="#00000000" Offset="0"/>
                <GradientStop Color="#FF000000" Offset="0.05"/>
              </LinearGradientBrush>
            </Grid.OpacityMask>
            <Image x:Name="ImagemGato" Stretch="Fill">
              <Image.OpacityMask>
                <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                  <GradientStop Color="#00000000" Offset="0"/>
                  <GradientStop Color="#FF000000" Offset="0.07"/>
                  <GradientStop Color="#FF000000" Offset="0.93"/>
                  <GradientStop Color="#00000000" Offset="1"/>
                </LinearGradientBrush>
              </Image.OpacityMask>
            </Image>
          </Grid>
        </Canvas>

        <!-- Frente da caixa com a fita -->
        <Rectangle Canvas.Left="290" Canvas.Top="560" Width="320" Height="280" RadiusX="6" RadiusY="6">
          <Rectangle.Fill>
            <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
              <GradientStop Color="#F0425A" Offset="0"/>
              <GradientStop Color="#B8142F" Offset="1"/>
            </LinearGradientBrush>
          </Rectangle.Fill>
        </Rectangle>
        <Rectangle Canvas.Left="423" Canvas.Top="560" Width="54" Height="280" Fill="#FFE9B0"/>

        <!-- Tampa com o laco; gira pelo canto inferior esquerdo, como dobradica -->
        <Canvas x:Name="Tampa" Canvas.Left="272" Canvas.Top="506">
          <Canvas.RenderTransform>
            <RotateTransform x:Name="GiroTampa" CenterX="0" CenterY="60"/>
          </Canvas.RenderTransform>
          <Path Fill="#FFE9B0" Stroke="#D9B45A" StrokeThickness="3"
                Data="M178,0 C120,-80 60,-60 80,-20 C95,5 140,5 178,0 Z"/>
          <Path Fill="#FFE9B0" Stroke="#D9B45A" StrokeThickness="3"
                Data="M178,0 C236,-80 296,-60 276,-20 C261,5 216,5 178,0 Z"/>
          <Rectangle Width="356" Height="60" RadiusX="7" RadiusY="7" Fill="#D92642"/>
          <Rectangle Canvas.Left="151" Width="54" Height="60" Fill="#FFE9B0"/>
          <Ellipse Canvas.Left="158" Canvas.Top="-20" Width="40" Height="34"
                   Fill="#FFF3CF" Stroke="#D9B45A" StrokeThickness="3"/>
        </Canvas>
      </Canvas>
    </Canvas>
  </Viewbox>
</Window>
'@

# ------------------------------- FUNÇÕES --------------------------------------

# Atalho: transforma segundos no tipo de tempo que o WPF usa.
function ConvertTo-Tempo([double]$Segundos) { [TimeSpan]::FromSeconds($Segundos) }

# Cria uma curva de movimento (suave, com quique etc.).
function New-Curva([string]$Tipo, [string]$Modo = 'EaseOut') {
    $curva = New-Object "System.Windows.Media.Animation.$Tipo"
    $curva.EasingMode = $Modo
    return $curva
}

# Anima uma propriedade passando por vários pontos.
# Cada ponto é: @(segundo, valor, curva opcional).
function Start-Animacao {
    param($Alvo, $Propriedade, [object[]]$Pontos)

    $animacao = New-Object System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames
    foreach ($ponto in $Pontos) {
        $quadro = New-Object System.Windows.Media.Animation.EasingDoubleKeyFrame
        $quadro.KeyTime = [System.Windows.Media.Animation.KeyTime]::FromTimeSpan((ConvertTo-Tempo $ponto[0]))
        $quadro.Value   = $ponto[1]
        if ($ponto.Count -gt 2) { $quadro.EasingFunction = $ponto[2] }
        [void]$animacao.KeyFrames.Add($quadro)
    }
    $Alvo.BeginAnimation($Propriedade, $animacao)
}

# Lê o GIF e devolve a lista de quadros prontos: imagem ampliada + duração (ms).
function Get-QuadrosGif([string]$Caminho) {
    $gif = [System.Drawing.Image]::FromFile($Caminho)
    try {
        $tempo  = [System.Drawing.Imaging.FrameDimension]::Time
        # 0x5100 guarda a duração de cada quadro: 4 bytes, em centésimos de segundo.
        $tempos = $gif.GetPropertyItem(0x5100).Value

        for ($i = 0; $i -lt $gif.GetFrameCount($tempo); $i++) {
            [void]$gif.SelectActiveFrame($tempo, $i)

            # O GIF é pequeno (56x56); ampliar com alta qualidade evita quadradinhos.
            $grande  = New-Object System.Drawing.Bitmap(448, 448)
            $desenho = [System.Drawing.Graphics]::FromImage($grande)
            $desenho.InterpolationMode = 'HighQualityBicubic'
            $desenho.DrawImage($gif, 0, 0, 448, 448)
            $desenho.Dispose()

            # Converte para o formato de imagem do WPF, passando por PNG na memória.
            $memoria = New-Object System.IO.MemoryStream
            $grande.Save($memoria, [System.Drawing.Imaging.ImageFormat]::Png)
            $grande.Dispose()
            $memoria.Position = 0
            $imagem = [System.Windows.Media.Imaging.BitmapFrame]::Create($memoria, 'None', 'OnLoad')
            $memoria.Dispose()

            [pscustomobject]@{
                Imagem  = $imagem
                Duracao = [Math]::Max(20, [BitConverter]::ToInt32($tempos, $i * 4) * 10)
            }
        }
    }
    finally { $gif.Dispose() }
}

# Transforma o texto em desenho, centralizado no alto e sem passar das bordas.
function Set-Mensagem([string]$Texto) {
    $fonte   = New-Object System.Windows.Media.Typeface('Segoe UI Black')
    $escrita = New-Object System.Windows.Media.FormattedText($Texto,
        [Globalization.CultureInfo]::GetCultureInfo('pt-BR'), 'LeftToRight',
        $fonte, 72, [System.Windows.Media.Brushes]::Yellow, 1.0)
    $escrita.TextAlignment = 'Center'
    $escrita.MaxTextWidth  = 840     # textos longos quebram em mais linhas
    $escrita.MaxTextHeight = 250
    $forma = $escrita.BuildGeometry((New-Object System.Windows.Point(30, 0)))

    # Encosta a base do texto logo acima do gato.
    $deslocar = New-Object System.Windows.Media.TranslateTransform(0, (235 - $forma.Bounds.Bottom))
    $forma.Transform = $deslocar

    # Duas cópias: a de trás faz o contorno, a da frente mantém a letra cheia.
    foreach ($nome in 'Mensagem', 'MensagemFrente') {
        $janela.FindName($nome).Data = $forma
    }
}

# Cria os confetes, todos saindo da boca da caixa em momentos diferentes.
function Add-Confetes([int]$Quantidade) {
    $cores   = '#FF4D6D', '#FFD91A', '#3DDC97', '#4CC9F0', '#B388FF', '#FF9F1C', '#FFFFFF'
    $sorteio = New-Object System.Random
    $area    = $janela.FindName('Confetes')
    $sobe    = New-Curva 'QuadraticEase' 'EaseOut'
    $desce   = New-Curva 'QuadraticEase' 'EaseIn'

    for ($i = 0; $i -lt $Quantidade; $i++) {
        $papel = New-Object System.Windows.Shapes.Rectangle
        $papel.Width   = $sorteio.Next(9, 18)
        $papel.Height  = $sorteio.Next(14, 26)
        $papel.Fill    = [System.Windows.Media.BrushConverter]::new().ConvertFromString($cores[$i % $cores.Count])
        $papel.Opacity = 0

        $giro    = New-Object System.Windows.Media.RotateTransform
        $posicao = New-Object System.Windows.Media.TranslateTransform(450, 555)
        $grupo   = New-Object System.Windows.Media.TransformGroup
        $grupo.Children.Add($giro)
        $grupo.Children.Add($posicao)
        $papel.RenderTransform = $grupo
        [void]$area.Children.Add($papel)

        # Sorteia quando sai, até onde sobe e onde cai.
        $inicio  = $TempoGato + $sorteio.NextDouble() * 3.2
        $topo    = $inicio + 0.7 + $sorteio.NextDouble() * 0.4
        $fim     = $topo + 1.8 + $sorteio.NextDouble() * 1.2
        $destino = 450 + ($sorteio.NextDouble() * 2 - 1) * 430
        $altura  = 20 + $sorteio.NextDouble() * 330

        Start-Animacao $posicao ([System.Windows.Media.TranslateTransform]::XProperty) @(
            @($inicio, 450), @($fim, $destino, $sobe))
        Start-Animacao $posicao ([System.Windows.Media.TranslateTransform]::YProperty) @(
            @($inicio, 555), @($topo, $altura, $sobe), @($fim, 880, $desce))
        Start-Animacao $giro ([System.Windows.Media.RotateTransform]::AngleProperty) @(
            @($inicio, 0), @($fim, $sorteio.Next(-900, 900)))
        Start-Animacao $papel ([System.Windows.UIElement]::OpacityProperty) @(
            @($inicio, 0), @(($inicio + 0.05), 1), @(($fim - 0.4), 1), @($fim, 0))
    }
}

# Passa os quadros do GIF uma única vez e volta para a pose de descanso.
function Start-Beijo([object[]]$Quadros) {
    $filme    = New-Object System.Windows.Media.Animation.ObjectAnimationUsingKeyFrames
    $instante = $TempoBeijo
    $ordem    = @($QuadroDescanso..$QuadroFinal) + $QuadroDescanso
    foreach ($n in $ordem) {
        $momento = [System.Windows.Media.Animation.KeyTime]::FromTimeSpan((ConvertTo-Tempo $instante))
        [void]$filme.KeyFrames.Add(
            (New-Object System.Windows.Media.Animation.DiscreteObjectKeyFrame($Quadros[$n].Imagem, $momento)))
        $instante += $Quadros[$n].Duracao / 1000
    }
    $janela.FindName('ImagemGato').BeginAnimation([System.Windows.Controls.Image]::SourceProperty, $filme)
}

# O roteiro: dispara todas as cenas. Cada uma espera o seu segundo para começar.
function Start-Roteiro([object[]]$Quadros) {
    $escala = [System.Windows.Media.ScaleTransform]
    $angulo = [System.Windows.Media.RotateTransform]::AngleProperty
    $opaco  = [System.Windows.UIElement]::OpacityProperty
    $salto  = New-Curva 'BackEase'
    $suave  = New-Curva 'CubicEase'

    # 1. A caixa aparece e balança, como se tivesse algo dentro.
    $caixa = $janela.FindName('EscalaCaixa')
    Start-Animacao $caixa $escala::ScaleXProperty @(@(0, 0), @(0.6, 1, $salto))
    Start-Animacao $caixa $escala::ScaleYProperty @(@(0, 0), @(0.6, 1, $salto))
    Start-Animacao $janela.FindName('GiroCaixa') $angulo @(
        @(1.0, 0), @(1.1, -4), @(1.25, 4), @(1.4, -4), @(1.55, 4), @(1.7, 0))

    # 2. A tampa abre e o gato sai.
    Start-Animacao $janela.FindName('GiroTampa') $angulo @(
        @($TempoTampa, 0), @(($TempoTampa + 0.7), -112, $salto))
    Start-Animacao $janela.FindName('Gato') ([System.Windows.Controls.Canvas]::TopProperty) @(
        @($TempoGato, 575), @(($TempoGato + 1.1), 262, $salto))
    Start-Beijo $Quadros

    # 3. Confetes e mensagem.
    Add-Confetes $QtdConfetes
    foreach ($nome in 'Mensagem', 'MensagemFrente') {
        Start-Animacao $janela.FindName($nome) $opaco @(
            @($TempoMensagem, 0), @(($TempoMensagem + 0.5), 1, $suave))
    }

    # 4. Tudo some aos poucos e a janela fecha.
    $sumir = New-Object System.Windows.Media.Animation.DoubleAnimation(1, 0, (ConvertTo-Tempo 0.6))
    $sumir.BeginTime = ConvertTo-Tempo $TempoFim
    $sumir.Add_Completed({ $janela.Close() })
    $janela.FindName('Palco').BeginAnimation($opaco, $sumir)
}

# --------------------------- PROGRAMA PRINCIPAL -------------------------------
try {
    $quadros = @(Get-QuadrosGif $ArquivoGif)
    $texto   = [IO.File]::ReadAllText($ArquivoMensagem, [Text.Encoding]::UTF8).Trim()

    # Transforma o XAML em janela e centraliza no monitor principal.
    $janela = [System.Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $Cenario))
    $largTela = [System.Windows.SystemParameters]::PrimaryScreenWidth
    $altTela  = [System.Windows.SystemParameters]::PrimaryScreenHeight
    $lado     = [Math]::Min($largTela, $altTela) * $FracaoDaTela
    $janela.Width  = $lado
    $janela.Height = $lado
    $janela.Left   = ($largTela - $lado) / 2
    $janela.Top    = ($altTela  - $lado) / 2

    $janela.FindName('ImagemGato').Source = $quadros[$QuadroDescanso].Imagem
    Set-Mensagem $texto

    # Formas de fechar antes do fim.
    $janela.Add_MouseLeftButtonDown({ $janela.Close() })
    $janela.Add_KeyDown({ if ($_.Key -eq 'Escape') { $janela.Close() } })

    # O roteiro só começa quando a janela já está na tela.
    $janela.Add_ContentRendered({ [void]$janela.Activate(); Start-Roteiro $quadros })
    [void]$janela.ShowDialog()
}
catch {
    # Ex.: gato.gif ou mensagem.txt não estão na mesma pasta do script.
    [void][System.Windows.MessageBox]::Show(
        "Erro ao abrir o presente.`n`n$($_.Exception.Message)", 'Presente')
}
