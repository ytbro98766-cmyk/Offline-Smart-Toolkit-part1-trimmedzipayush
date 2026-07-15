import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet } from 'react-native';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { makePassportPhoto, downloadImageWeb } from '@/services/imageProcessing';

const SIZES = [
  { label: 'Passport 35×45mm', w: 413, h: 531 },
  { label: 'Passport 40×50mm', w: 472, h: 591 },
  { label: 'Stamp 25×35mm',    w: 295, h: 413 },
  { label: 'Visa 2×2 inch',    w: 600, h: 600 },
];

export default function FaceCenterScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [selectedSize, setSelectedSize] = useState(SIZES[0]);

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await makePassportPhoto(uri, selectedSize.w, selectedSize.h);
      setResult(out.uri);
      setSuccess('Photo centered and resized!');
    } catch { setError('Processing failed.'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Face Center Tool" processLabel="Center & Resize"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'face_centered.jpg') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />

      <View style={[styles.infoBanner, { backgroundColor: '#3B82F610', borderColor: '#3B82F630' }]}>
        <Text style={[styles.infoTxt, { color: colors.foreground }]}>
          📸 Centers the image and resizes to standard passport dimensions. For best results, use a photo where the face is centered.
        </Text>
      </View>

      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Output Size</Text>
      {SIZES.map(s => {
        const sel = selectedSize.label === s.label;
        return (
          <TouchableOpacity key={s.label}
            style={[styles.row, { borderColor: sel ? colors.primary : colors.border, backgroundColor: sel ? colors.primary + '08' : colors.card, borderWidth: sel ? 2 : 1 }]}
            onPress={() => { setSelectedSize(s); setResult(null); }}>
            <View style={[styles.radioDot, { borderColor: sel ? colors.primary : colors.border }]}>
              {sel && <View style={[styles.radioFill, { backgroundColor: colors.primary }]} />}
            </View>
            <Text style={[styles.rowLabel, { color: colors.foreground, fontFamily: 'Inter_500Medium' }]}>{s.label}</Text>
            <Text style={[styles.rowSub, { color: colors.mutedForeground }]}>{s.w}×{s.h}px</Text>
          </TouchableOpacity>
        );
      })}

      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  infoBanner: { marginTop: 12, padding: 12, borderRadius: 10, borderWidth: 1 },
  infoTxt: { fontSize: 12, lineHeight: 18 },
  label: { fontSize: 14, marginTop: 20, marginBottom: 10 },
  row: { flexDirection: 'row', alignItems: 'center', gap: 10, padding: 12, borderRadius: 10, marginBottom: 6 },
  radioDot: { width: 18, height: 18, borderRadius: 9, borderWidth: 2, alignItems: 'center', justifyContent: 'center' },
  radioFill: { width: 9, height: 9, borderRadius: 5 },
  rowLabel: { flex: 1, fontSize: 13 },
  rowSub: { fontSize: 11 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
