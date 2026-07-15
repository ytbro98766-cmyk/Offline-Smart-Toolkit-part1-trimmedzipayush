import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet } from 'react-native';
import { RangeSlider } from '@/components/RangeSlider';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { enhanceImageWeb, downloadImageWeb } from '@/services/imageProcessing';

export default function EnhanceScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [brightness, setBrightness] = useState(0);
  const [contrast, setContrast] = useState(0);
  const [saturation, setSaturation] = useState(0);

  const autoEnhance = () => { setBrightness(0.05); setContrast(0.1); setSaturation(0.1); setResult(null); };

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await enhanceImageWeb(uri, brightness, contrast, saturation);
      setResult(out);
      setSuccess('Enhancement applied!');
    } catch { setError('Processing failed (web Canvas required).'); }
    finally { setProcessing(false); }
  };

  const sliders = [
    { label: 'Brightness', value: brightness, set: setBrightness, color: '#F59E0B' },
    { label: 'Contrast',   value: contrast,   set: setContrast,   color: '#6366F1' },
    { label: 'Saturation', value: saturation, set: setSaturation, color: '#EC4899' },
  ];

  return (
    <ToolScaffold
      title="Photo Enhance"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'enhanced.jpg') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); setBrightness(0); setContrast(0); setSaturation(0); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />

      <TouchableOpacity style={[styles.autoBtn, { borderColor: colors.primary + '60' }]} onPress={autoEnhance}>
        <Text style={[styles.autoBtnTxt, { color: colors.primary, fontFamily: 'Inter_600SemiBold' }]}>✨ Auto Enhance</Text>
      </TouchableOpacity>

      {sliders.map(s => (
        <View key={s.label} style={styles.sliderBlock}>
          <RangeSlider
            label={s.label}
            value={s.value}
            min={-0.5} max={0.5} step={0.05}
            displayValue={`${s.value > 0 ? '+' : ''}${Math.round(s.value * 100)}%`}
            onValueChange={v => { s.set(parseFloat(v.toFixed(2))); setResult(null); }}
            color={s.color}
          />
        </View>
      ))}

      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  autoBtn: { marginTop: 16, padding: 12, borderRadius: 10, borderWidth: 1, alignItems: 'center' },
  autoBtnTxt: { fontSize: 14 },
  sliderBlock: { marginTop: 16 },
  sliderHeader: { flexDirection: 'row', justifyContent: 'space-between', marginBottom: 4 },
  sliderLabel: { fontSize: 13 },
  sliderVal: { fontSize: 13 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
