program GrapherTest;

// Windows: рабочее окно FMX и консоль для диагностического вывода WriteIn.
{$IFDEF MSWINDOWS}
{$APPTYPE CONSOLE}
{$ENDIF}

// Тестовый FMX-проект иерархии GRAPHER (TogsMapSpace + ogcSkiaDrawer).
// Рядом с exe (или в папке проекта) ожидаются sample.geojson и папка Fonts.

uses
  System.SysUtils,
{$IFDEF MSWINDOWS}
  PythonEngine in '..\..\Win64\Python4Delphi\Source\PythonEngine.pas',
  VarPyth in '..\..\Win64\Python4Delphi\Source\VarPyth.pas',
  MethodCallBack in '..\..\Win64\Python4Delphi\Source\MethodCallBack.pas',
  ogcPythonMouseHook in '..\ogcPythonMouseHook.pas',
  GrapherPythonTests in 'GrapherPythonTests.pas',
{$ENDIF}
  System.StartUpCopy,
  FMX.Forms,
  FMX.Skia,
  Writer in '..\..\GMF\Writer.pas',
  ogcMemStream in '..\ogcMemStream.pas',
  ogcBasic in '..\ogcBasic.pas',
  ogcMathUtils in '..\ogcMathUtils.pas',
  ogcProperties in '..\ogcProperties.pas',
  ogcClipPolyline in '..\ogcClipPolyline.pas',
  ogcGeometry in '..\ogcGeometry.pas',
  ttfGeometry in '..\ttfGeometry.pas',
  ogcCallbackTypes in '..\ogcCallbackTypes.pas',
  ogcLType in '..\ogcLType.pas',
  ogcTypedCollect in '..\ogcTypedCollect.pas',
  ogcLTDrawer in '..\ogcLTDrawer.pas',
  GMFGeometry in '..\GMFGeometry.pas',
  ogcMapSpace in '..\ogcMapSpace.pas',
  ogcSkiaDrawer in '..\ogcSkiaDrawer.pas',
  ogcMouseController in '..\ogcMouseController.pas',
  ogcMouseMarker in '..\ogcMouseMarker.pas',
  ogcSelectedObjects in '..\ogcSelectedObjects.pas',
  ogcMouseSelector in '..\ogcMouseSelector.pas',
  ogcRegistry in '..\ogcRegistry.pas',
  ogcMouseOperations in '..\ogcMouseOperations.pas',
  GrapherMarkerProbe in 'GrapherMarkerProbe.pas',
  GrapherHookTests in 'GrapherHookTests.pas',
  GrapherTestMain in 'GrapherTestMain.pas' {FormGrapherTest},
  ogcMapIndex in '..\ogcMapIndex.pas';

{$R *.res}

begin
{$IFDEF MSWINDOWS}
 SetWriterLogFile('');
 WriteIn(['GrapherTest: start']);
{$ENDIF}
{$IFDEF ANDROID}
// строки GMF (AnsiString) - cp1251, как в AndroGMF
  SetMultiByteConversionCodePage(1251);
{$ENDIF}
  GlobalUseSkia := True;
  Application.Initialize;
  Application.CreateForm(TFormGrapherTest, FormGrapherTest);
  Application.Run;
end.
