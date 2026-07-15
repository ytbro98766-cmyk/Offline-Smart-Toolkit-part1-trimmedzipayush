import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet } from 'react-native';
import { MaterialCommunityIcons } from '@expo/vector-icons';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { convertFormat, downloadImageWeb } from '@/services/imageProcessing';

const FORMATS = [
  { label: 'JPEG', value: 'jpeg' as const, icon: 'file-image', desc: 'Smaller size, photos', color: '#F59E0B' },
  { label: 'PNG',  value: 'png'  as const, icon: 'file-png-box', desc: 'Lossless, transparency', color: '#10B981' },
  { label: 'WEBP', value: 'webp' as const, icon: 'web', desc: 'Modern, web-optimized', color: '#6366F1' },
];

export default function ConverterScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [fmt, setFmt] = useState<'jpeg' | 'png' | 'webp'>('png');

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await convertFormat(uri, fmt, 90);
      setResult(out.uri);
      setSuccess(`Converted to ${fmt.toUpperCase()}!`);
    } catch { setError('Conversion failed.'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Image Converter" processLabel="Convert"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, `converted.${fmt}`) : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />
      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Output Format</Text>
      <View style={styles.fmtRow}>
        {FORMATS.map(f => {
          const sel = fmt === f.value;
          return (
            <TouchableOpacity key={f.value}
              style={[styles.fmtCard, { borderColor: sel ? f.color : colors.border, backgroundColor: sel ? f.color + '10' : colors.card, borderWidth: sel ? 2 : 1 }]}
              onPress={() => { setFmt(f.value); setResult(null); }}>
              <MaterialCommunityIcons name={f.icon as any} size={28} color={sel ? f.color : colors.mutedForeground} />
              <Text style={[styles.fmtLabel, { color: sel ? f.color : colors.foreground, fontFamily: 'Inter_700Bold' }]}>{f.label}</Text>
              <Text style={[styles.fmtDesc, { color: colors.mutedForeground }]}>{f.desc}</Text>
            </TouchableOpacity>
          );
        })}
      </View>
      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  label: { fontSize: 14, marginTop: 20, marginBottom: 12 },
  fmtRow: { flexDirection: 'row', gap: 10 },
  fmtCard: { flex: 1, padding: 14, borderRadius: 12, alignItems: 'center', gap: 6 },
  fmtLabel: { fontSize: 14 },
  fmtDesc: { fontSize: 10, textAlign: 'center' },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
