unit PTLAudioEngine;

interface

uses
  Windows, Messages, SysUtils, Classes, Dialogs, Math, openAl, PTLTypes;

Type
PTL_Audio_Buffer = PTL_Uint;
PTL_Orientation = array [0..5] of PTL_Float;

// EFX Constants
PTL_Audio_Source = record
    Buffer: PTL_Uint;
    Source: PTL_Uint;
    Pos:PTL_Point_3D;
    Pitch, Gain: PTL_Float;
    vPos, vVel: PTL_Vector_3D;
    Looping:PTL_Bool;
    // EFX Fields
    DirectFilter: PALuint;
    AuxiliarySendFilter: array [0..3] of PTL_Uint;
    EffectSend: array [0..5] of PTL_Uint;
    IsEFXEnabled: PTL_Bool;
  public
      procedure Create(var aBuf: PTL_Uint);   overload;
      procedure Create(filename: String); overload;
      procedure Play;
      procedure Pause;
      procedure Stop;
      procedure Free;
      procedure Update;
      procedure Set_Position(uPos:PTL_Point_3D);
      procedure Set_Loop(b: PTL_Bool);
      procedure Set_Pitch(f: PTL_Float);
      procedure Set_Gain(f:PTL_Float);

      // EFX Procedures
      procedure EnableEFX;
      procedure DisableEFX;
      procedure SetReverbEffect(const Density, Diffusion, Gain, GainHF, DecayTime, DecayHFRatio: PTL_Float);
      procedure SetChorusEffect(const Waveform, Phase, Rate, Depth, Feedback, Delay: PTL_Float);
      procedure SetDistortionEffect(const Edge, Gain, LowpassCutoff: PTL_Float);
      procedure SetEchoEffect(const Delay, LRDalay, Damping, Feedback, Spread: PTL_Float);
      procedure SetFlangerEffect(const Waveform, Phase, Rate, Depth, Feedback, Delay: PTL_Float);
      procedure SetFrequencyShifterEffect(const Frequency, LeftDirection, RightDirection: PTL_Float);
      procedure SetVocalMorpherEffect(const PhonemeA, PhonemeACoarseTuning, PhonemeB, PhonemeBCoarseTuning, Waveform, Rate: PTL_Float);
      procedure SetPitchShifterEffect(const CoarseTune, FineTune: PTL_Float);
      procedure SetRingModulatorEffect(const Frequency, HighpassCutoff, Waveform: PTL_Float);
      procedure SetAutowahEffect(const AttackTime, ReleaseTime, Resonance, PeakGain: PTL_Float);
      procedure SetCompressorEffect(const OnOff: PTL_Bool);
      procedure SetEqualizerEffect(const LowGain, LowCutoff, Mid1Gain, Mid1Center, Mid1Width, Mid2Gain, Mid2Center, Mid2Width, HighGain, HighCutoff: PTL_Float);
end;

PTL_Audio_Listener = record
    Pos, LookAt, LookUp: PTL_Point_3D;
    vPos, vVel: PTL_Vector_3D;
    vOrient: PTL_Orientation;
  public
      procedure Create;
      procedure Set_Pos(uPos:PTL_Point_3D);
      procedure Set_Orient(ulAt, ulUp:PTL_Point_3D);
      procedure Update;
end;

var
    audioEngineInit:boolean = false;
    alutArgv: array of PalByte;
    EFXSupported: boolean = false;
    alcDevice: PALCdevice;
    alcContext: PALCcontext;


procedure Init_AudioEngine;
procedure Free_AudioEngine;
procedure CheckEFXSupport;

implementation

//*-----------------PTLAudioEngine (Procedures)------------------------------*//

procedure Init_AudioEngine;
begin
    if InitOpenAL() then begin
        alcDevice := alcOpenDevice(nil);
        if alcDevice <> nil then begin
            alcContext := alcCreateContext(alcDevice, nil);
            alcMakeContextCurrent(alcContext);

            audioEngineInit:=true;
            CheckEFXSupport;
        end else ShowMessage('Нет аудио устройства');
    end else ShowMessage('Нет аудио библиотеки');
end;

procedure CheckEFXSupport;
var
    major, minor: TALInt;
begin
    if audioEngineInit then begin
        if alcIsExtensionPresent(alcDevice, ALC_EXT_EFX_NAME) then begin //alIsExtensionPresent
            EFXSupported := true;
            alcGetIntegerv(alcDevice, ALC_EFX_MAJOR_VERSION, 1, @major);
            alcGetIntegerv(alcDevice, ALC_EFX_MINOR_VERSION, 1, @minor);
          //  ShowMessage('EFX ver:' +IntToStr(minor));
            // Показываем версию EFX
        end else ShowMessage('Не поддерживается EFX');
    end;
end;

procedure Free_AudioEngine;
begin
    if audioEngineInit then begin
        alcMakeContextCurrent(nil);
        alcDestroyContext(alcContext);
        alcCloseDevice(alcDevice);
        audioEngineInit := false;
    end;
end;

procedure LoadAudioFileToBuf(path:String; var buf : PTL_Audio_Buffer);
var format: TALEnum;
    size, freq: TALSizei;
    loop: TALInt;
    data: TALVoid;
begin
    if audioEngineInit then begin
        if FileExists(path) then begin
            if (ExtractFileExt(path) = '.wav') then begin
                AlGenBuffers(1, @buf);
                AlLoadWavFile(path, format, data, size, freq, loop);
                AlBufferData(buf, format, data, size, freq);
                AlutUnloadWav(format, data, size, freq);
            end else ShowMessage('Аудиофайл ' +path+ ' не является форматом wav');
        end else ShowMessage('Аудиофайл ' +path+ ' не найден');
    end;
end;

procedure AudioSourcePitch(var Sour: PTL_Uint; pitch: TALfloat);
begin
    if audioEngineInit then AlSourcef ( Sour, AL_PITCH, pitch);
end;

procedure AudioSourceGain(var Sour: PTL_Uint; gain: TALfloat);
begin
    if audioEngineInit then AlSourcef ( Sour, AL_GAIN, gain);
end;

procedure CreateAudioSource(var Sour: PTL_Uint; var aBuf: PTL_Audio_Buffer);
begin
    if audioEngineInit then begin
        AlGenSources(1, @Sour);
        AlSourcei ( Sour, AL_BUFFER, aBuf);
        AudioSourcePitch(Sour, PTL_Float(1.0));
        AudioSourceGain(Sour, PTL_Float(1.0));
        AlSourcei ( Sour, AL_LOOPING, AL_TRUE);
    end;
end;

//*----------------------PTL_Audio_Source------------------------------------*//

procedure PTL_Audio_Source.Create(var aBuf: PTL_Uint);
begin
    if audioEngineInit then begin
        Buffer:=aBuf;
        CreateAudioSource(Source, Buffer);
        Set_Position(Set_Point(0,0.0,0));

        Set_Loop(True);
        Set_Pitch(PTL_Float(1.0));
        Set_Gain(PTL_Float(1.0));
        IsEFXEnabled := False;

        // Инициализация фильтров
        DirectFilter := 0;
        for var i := 0 to 3 do begin
            AuxiliarySendFilter[i] := 0;
            EffectSend[i] := 0;
        end;
    end;
end;

procedure PTL_Audio_Source.Create(filename: String);
begin
    if audioEngineInit then begin
        LoadAudioFileToBuf(filename, Buffer);
        Create(Buffer);
    end;
end;

procedure PTL_Audio_Source.Play;
begin
    AlSourcePlay(Source);
end;

procedure PTL_Audio_Source.Pause;
begin
    AlSourcePause(Source);
end;

procedure PTL_Audio_Source.Stop;
begin
    AlSourceStop(Source);
end;

procedure PTL_Audio_Source.Free;
begin
    if IsEFXEnabled then begin
        // Освобождаем EFX ресурсы
        if DirectFilter^ <> 0 then begin
            AlDeleteFilters(1, DirectFilter);
        end;
        for var i := 0 to 3 do begin
            if AuxiliarySendFilter[i] <> 0 then begin
                AlDeleteFilters(1, @AuxiliarySendFilter[i]);
            end;
            if EffectSend[i] <> 0 then begin
                AlDeleteEffects(1, @EffectSend[i]);
            end;
        end;
    end;
    AlDeleteBuffers(1, @Buffer);
    AlDeleteSources(1, @Source);
end;

procedure PTL_Audio_Source.Update;
begin
    Set_Position(Pos);
    Set_Loop(Looping);
    Set_Pitch(Pitch);
    Set_Gain(Gain);
end;

procedure PTL_Audio_Source.Set_Position(uPos: PTL_Point_3D);
begin
        Pos:=uPos;
        vPos:=Set_Vector(Pos);
        vVel:=Set_Vector(Set_Point(0,0,1.0));
        AlSourcefv(Source, AL_POSITION, @vPos);
        AlSourcefv(Source, AL_VELOCITY, @vVel);
end;

procedure PTL_Audio_Source.Set_Loop(b: PTL_Bool);
begin
        Looping := b;
        if Looping then
            AlSourcei(Source, AL_LOOPING, AL_TRUE)
        else
            AlSourcei(Source, AL_LOOPING, AL_FALSE);
end;

procedure PTL_Audio_Source.Set_Pitch(f: PTL_Float);
begin
        Pitch:= f;
        AudioSourcePitch(Source, Pitch);
end;

procedure PTL_Audio_Source.Set_Gain(f: PTL_Float);
begin
        Gain:= f;
        AudioSourceGain(Source, Gain);
end;

// EFX Procedures
procedure PTL_Audio_Source.EnableEFX;
begin
    if EFXSupported and audioEngineInit then begin
      //  IsEFXEnabled := True;
        // Создаем фильтры и эффекты
    //    AlGenFilters(1, DirectFilter);
     {   for var i := 0 to 5 do begin
            AlGenEffects(1, @EffectSend);
            AlGenFilters(1, @AuxiliarySendFilter);
        end;   }
    end;
end;

procedure PTL_Audio_Source.DisableEFX;
begin
    if IsEFXEnabled and audioEngineInit then begin
      //  IsEFXEnabled := False;
        // Отключаем EFX
    {    AlSourcei(Source, AL_DIRECT_FILTER, AL_NONE);
        for var i := 0 to 5 do begin
            AlSourcei(Source, AL_AUXILIARY_SEND_FILTER + i, AL_NONE);
        end; }
    end;
end;

procedure PTL_Audio_Source.SetReverbEffect(const Density, Diffusion, Gain, GainHF, DecayTime, DecayHFRatio: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        // Устанавливаем эффект реверберации
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_REVERB);
        AlEffectf(EffectSend[0], AL_REVERB_DENSITY, Density);
        AlEffectf(EffectSend[0], AL_REVERB_DIFFUSION, Diffusion);
        AlEffectf(EffectSend[0], AL_REVERB_GAIN, Gain);
        AlEffectf(EffectSend[0], AL_REVERB_GAINHF, GainHF);
        AlEffectf(EffectSend[0], AL_REVERB_DECAY_TIME, DecayTime);
        AlEffectf(EffectSend[0], AL_REVERB_DECAY_HFRATIO, DecayHFRatio);

        // Применяем эффект
        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetChorusEffect(const Waveform, Phase, Rate, Depth, Feedback, Delay: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_CHORUS);
        AlEffecti(EffectSend[0], AL_CHORUS_WAVEFORM, Round(Waveform));
        AlEffectf(EffectSend[0], AL_CHORUS_PHASE, Phase);
        AlEffectf(EffectSend[0], AL_CHORUS_RATE, Rate);
        AlEffectf(EffectSend[0], AL_CHORUS_DEPTH, Depth);
        AlEffectf(EffectSend[0], AL_CHORUS_FEEDBACK, Feedback);
        AlEffectf(EffectSend[0], AL_CHORUS_DELAY, Delay);

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetDistortionEffect(const Edge, Gain, LowpassCutoff: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_DISTORTION);
        AlEffectf(EffectSend[0], AL_DISTORTION_EDGE, Edge);
        AlEffectf(EffectSend[0], AL_DISTORTION_GAIN, Gain);
        AlEffectf(EffectSend[0], AL_DISTORTION_LOWPASS_CUTOFF, LowpassCutoff);

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetEchoEffect(const Delay, LRDalay, Damping, Feedback, Spread: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_ECHO);
        AlEffectf(EffectSend[0], AL_ECHO_DELAY, Delay);
        AlEffectf(EffectSend[0], AL_ECHO_LRDELAY, LRDalay);
        AlEffectf(EffectSend[0], AL_ECHO_DAMPING, Damping);
        AlEffectf(EffectSend[0], AL_ECHO_FEEDBACK, Feedback);
        AlEffectf(EffectSend[0], AL_ECHO_SPREAD, Spread);

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetFlangerEffect(const Waveform, Phase, Rate, Depth, Feedback, Delay: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_FLANGER);
        AlEffecti(EffectSend[0], AL_FLANGER_WAVEFORM, Round(Waveform));
        AlEffectf(EffectSend[0], AL_FLANGER_PHASE, Phase);
        AlEffectf(EffectSend[0], AL_FLANGER_RATE, Rate);
        AlEffectf(EffectSend[0], AL_FLANGER_DEPTH, Depth);
        AlEffectf(EffectSend[0], AL_FLANGER_FEEDBACK, Feedback);
        AlEffectf(EffectSend[0], AL_FLANGER_DELAY, Delay);

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetFrequencyShifterEffect(const Frequency, LeftDirection, RightDirection: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_FREQUENCY_SHIFTER);
        AlEffectf(EffectSend[0], AL_FREQUENCY_SHIFTER_FREQUENCY, Frequency);
        AlEffecti(EffectSend[0], AL_FREQUENCY_SHIFTER_LEFT_DIRECTION, Round(LeftDirection));
        AlEffecti(EffectSend[0], AL_FREQUENCY_SHIFTER_RIGHT_DIRECTION, Round(RightDirection));

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetVocalMorpherEffect(const PhonemeA, PhonemeACoarseTuning, PhonemeB, PhonemeBCoarseTuning, Waveform, Rate: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_VOCAL_MORPHER);
        AlEffecti(EffectSend[0], AL_VOCAL_MORPHER_PHONEMEA, Round(PhonemeA));
        AlEffectf(EffectSend[0], AL_VOCAL_MORPHER_PHONEMEA_COARSE_TUNING, PhonemeACoarseTuning);
        AlEffecti(EffectSend[0], AL_VOCAL_MORPHER_PHONEMEB, Round(PhonemeB));
        AlEffectf(EffectSend[0], AL_VOCAL_MORPHER_PHONEMEB_COARSE_TUNING, PhonemeBCoarseTuning);
        AlEffecti(EffectSend[0], AL_VOCAL_MORPHER_WAVEFORM, Round(Waveform));
        AlEffectf(EffectSend[0], AL_VOCAL_MORPHER_RATE, Rate);

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetPitchShifterEffect(const CoarseTune, FineTune: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_PITCH_SHIFTER);
        AlEffecti(EffectSend[0], AL_PITCH_SHIFTER_COARSE_TUNE, Round(CoarseTune));
        AlEffecti(EffectSend[0], AL_PITCH_SHIFTER_FINE_TUNE, Round(FineTune));

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetRingModulatorEffect(const Frequency, HighpassCutoff, Waveform: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_RING_MODULATOR);
        AlEffectf(EffectSend[0], AL_RING_MODULATOR_FREQUENCY, Frequency);
        AlEffectf(EffectSend[0], AL_RING_MODULATOR_HIGHPASS_CUTOFF, HighpassCutoff);
        AlEffecti(EffectSend[0], AL_RING_MODULATOR_WAVEFORM, Round(Waveform));

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetAutowahEffect(const AttackTime, ReleaseTime, Resonance, PeakGain: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_AUTOWAH);
        AlEffectf(EffectSend[0], AL_AUTOWAH_ATTACK_TIME, AttackTime);
        AlEffectf(EffectSend[0], AL_AUTOWAH_RELEASE_TIME, ReleaseTime);
        AlEffectf(EffectSend[0], AL_AUTOWAH_RESONANCE, Resonance);
        AlEffectf(EffectSend[0], AL_AUTOWAH_PEAK_GAIN, PeakGain);

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetCompressorEffect(const OnOff: PTL_Bool);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_COMPRESSOR);
        AlEffecti(EffectSend[0], AL_COMPRESSOR_ONOFF, Ord(OnOff));

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

procedure PTL_Audio_Source.SetEqualizerEffect(const LowGain, LowCutoff, Mid1Gain, Mid1Center, Mid1Width, Mid2Gain, Mid2Center, Mid2Width, HighGain, HighCutoff: PTL_Float);
begin
    if IsEFXEnabled and EFXSupported and audioEngineInit then begin
        AlEffecti(EffectSend[0], AL_EFFECT_TYPE, AL_EFFECT_EQUALIZER);
        AlEffectf(EffectSend[0], AL_EQUALIZER_LOW_GAIN, LowGain);
        AlEffectf(EffectSend[0], AL_EQUALIZER_LOW_CUTOFF, LowCutoff);
        AlEffectf(EffectSend[0], AL_EQUALIZER_MID1_GAIN, Mid1Gain);
        AlEffectf(EffectSend[0], AL_EQUALIZER_MID1_CENTER, Mid1Center);
        AlEffectf(EffectSend[0], AL_EQUALIZER_MID1_WIDTH, Mid1Width);
        AlEffectf(EffectSend[0], AL_EQUALIZER_MID2_GAIN, Mid2Gain);
        AlEffectf(EffectSend[0], AL_EQUALIZER_MID2_CENTER, Mid2Center);
        AlEffectf(EffectSend[0], AL_EQUALIZER_MID2_WIDTH, Mid2Width);
        AlEffectf(EffectSend[0], AL_EQUALIZER_HIGH_GAIN, HighGain);
        AlEffectf(EffectSend[0], AL_EQUALIZER_HIGH_CUTOFF, HighCutoff);

        AlSource3i(Source, AL_AUXILIARY_SEND_FILTER, EffectSend[0], 0, AL_NONE);
    end;
end;

//*---------------------PTL_Audio_Listener-----------------------------------*//

procedure PTL_Audio_Listener.Create;
begin
    Set_Pos(Set_Point(0,0,0.0));
    Set_Orient(Set_Point(0,0,-1.0), Set_Point(0,1.0,0));
end;

procedure PTL_Audio_Listener.Set_Pos(uPos: PTL_Point_3D);
begin
        Pos:=uPos;
        vPos:=Set_Vector(Pos);
        vVel:=Set_Vector(Set_Point(0,0,1.0));
        AlListenerfv(AL_POSITION, @vPos);
        AlListenerfv(AL_VELOCITY, @vVel);
end;

procedure PTL_Audio_Listener.Set_Orient(ulAt: PTL_Point_3D; ulUp: PTL_Point_3D);
begin
        LookAt:=ulAt; LookUp:=ulUp;
        vOrient[0]:=ulAt.x; vOrient[1]:=ulAt.y; vOrient[2]:=ulAt.z;
        vOrient[3]:=ulUp.x; vOrient[4]:=ulUp.y; vOrient[5]:=ulUp.z;
        AlListenerfv(AL_ORIENTATION, @vOrient);
end;

procedure PTL_Audio_Listener.Update;
begin
        Set_Pos(Pos);
        Set_Orient(LookAt, LookUp);
end;

end.

