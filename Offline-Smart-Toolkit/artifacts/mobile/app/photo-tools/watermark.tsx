import React, { useState } from 'react';
import { View, Text, TextInput, Image, StyleSheet } from 'react-native';
import { RangeSlider } from '@/components/RangeSlider';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { addWatermarkWeb, downloadImageWeb } from '@/services/imageProcessing';

export default function WatermarkScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [text, setText] = useState('CSC Smart Toolkit');
  const [opacity, setOpacity] = useState(0.5);

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    if (!text.trim()) { setError('Enter watermark text.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await addWatermarkWeb(uri, text.trim(), opacity);
      setResult(out);
      setSuccess('Watermark added!');
    } catch { setError('Processing failed (web Canvas required).'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Watermark Tool" processLabel="Add Watermark"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'watermarked.jpg') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); setText('CSC Smart Toolkit'); setOpacity(0.5); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />

      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Watermark Text</Text>
      <TextInput
        value={text} onChangeText={v => { setText(v); setResult(null); }}
        placeholder="Enter watermark text"
        placeholderTextColor={colors.mutedForeground}
        style={[styles.input, { backgroundColor: colors.muted, color: colors.foreground, fontFamily: 'Inter_400Regular' }]}
      />

      <RangeSlider
        label="Opacity"
        value={opacity}
        min={0.1} max={1} step={0.1}
        displayValue={`${Math.round(opacity * 100)}%`}
        onValueChange={v => { setOpacity(parseFloat(v.toFixed(2))); setResult(null); }}
      />

      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  label: { fontSize: 14, marginTop: 20, marginBottom: 10 },
  input: { borderRadius: 10, paddingHorizontal: 14, paddingVertical: 12, fontSize: 14 },
  opacityHeader: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginTop: 20, marginBottom: 4 },
  opacityVal: { fontSize: 14 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
