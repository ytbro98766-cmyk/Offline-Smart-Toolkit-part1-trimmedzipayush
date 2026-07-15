import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet } from 'react-native';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { makePassportPhoto, downloadImageWeb } from '@/services/imageProcessing';

const SIZES = [
  { label: 'Passport (35×45 mm)',   w: 413,  h: 531  },
  { label: 'Stamp Size (25×35 mm)', w: 295,  h: 413  },
  { label: 'Visa Photo (2×2 inch)', w: 600,  h: 600  },
  { label: '50×50 mm',              w: 591,  h: 591  },
];

const BG_OPTS = ['white', 'blue', 'original'];

export default function PassportScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [selectedSize, setSelectedSize] = useState(SIZES[0]);
  const [bg, setBg] = useState('white');

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await makePassportPhoto(uri, selectedSize.w, selectedSize.h);
      setResult(out.uri);
      setSuccess('Passport photo created!');
    } catch (e) {
      setError('Processing failed.');
    } finally {
      setProcessing(false);
    }
  };

  return (
    <ToolScaffold
      title="Passport Photo Maker"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'passport_photo.jpg') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing}
      hasResult={!!result}
      errorMessage={error}
      successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} label="Select your photo" />

      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Photo Size</Text>
      {SIZES.map(s => (
        <TouchableOpacity
          key={s.label}
          style={[styles.radioRow, {
            borderColor: selectedSize.label === s.label ? colors.primary : colors.border,
            backgroundColor: selectedSize.label === s.label ? colors.primary + '0A' : colors.card,
            borderWidth: selectedSize.label === s.label ? 2 : 1,
          }]}
          onPress={() => { setSelectedSize(s); setResult(null); }}
        >
          <View style={[styles.radioDot, { borderColor: selectedSize.label === s.label ? colors.primary : colors.border }]}>
            {selectedSize.label === s.label && <View style={[styles.radioFill, { backgroundColor: colors.primary }]} />}
          </View>
          <Text style={[styles.radioLabel, { color: colors.foreground, fontFamily: 'Inter_500Medium' }]}>{s.label}</Text>
          <Text style={[styles.radioSub, { color: colors.mutedForeground, fontFamily: 'Inter_400Regular' }]}>{s.w}×{s.h}px</Text>
        </TouchableOpacity>
      ))}

      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Background</Text>
      <View style={styles.chipRow}>
        {BG_OPTS.map(b => {
          const sel = bg === b;
          return (
            <TouchableOpacity key={b} style={[styles.chip, {
              borderColor: sel ? colors.primary : colors.border,
              backgroundColor: sel ? colors.primary + '12' : colors.card,
              borderWidth: sel ? 2 : 1,
            }]} onPress={() => setBg(b)}>
              <Text style={[styles.chipTxt, { color: sel ? colors.primary : colors.foreground, fontFamily: sel ? 'Inter_600SemiBold' : 'Inter_400Regular' }]}>
                {b.charAt(0).toUpperCase() + b.slice(1)}
              </Text>
            </TouchableOpacity>
          );
        })}
      </View>

      {result && (
        <View style={{ marginTop: 16 }}>
          <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Result</Text>
          <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />
        </View>
      )}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  label: { fontSize: 14, marginTop: 20, marginBottom: 10 },
  radioRow: {
    flexDirection: 'row', alignItems: 'center', gap: 10,
    padding: 12, borderRadius: 10, marginBottom: 6,
  },
  radioDot: { width: 18, height: 18, borderRadius: 9, borderWidth: 2, alignItems: 'center', justifyContent: 'center' },
  radioFill: { width: 9, height: 9, borderRadius: 5 },
  radioLabel: { flex: 1, fontSize: 13 },
  radioSub: { fontSize: 11 },
  chipRow: { flexDirection: 'row', gap: 8, flexWrap: 'wrap' },
  chip: { paddingHorizontal: 14, paddingVertical: 8, borderRadius: 20 },
  chipTxt: { fontSize: 13 },
  resultImg: { width: '100%', height: 220, borderRadius: 12, marginTop: 8 },
});
