import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet } from 'react-native';
import { MaterialCommunityIcons } from '@expo/vector-icons';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { flipImage, downloadImageWeb } from '@/services/imageProcessing';

export default function MirrorScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [dir, setDir] = useState<'horizontal' | 'vertical'>('horizontal');

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await flipImage(uri, dir);
      setResult(out.uri);
      setSuccess(`${dir === 'horizontal' ? 'Horizontal' : 'Vertical'} mirror applied!`);
    } catch { setError('Processing failed.'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Mirror Tool" processLabel="Apply Mirror"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'mirrored.png') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />
      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Mirror Direction</Text>
      <View style={styles.optionRow}>
        {(['horizontal', 'vertical'] as const).map(d => {
          const sel = dir === d;
          return (
            <TouchableOpacity key={d}
              style={[styles.optCard, { borderColor: sel ? colors.primary : colors.border, backgroundColor: sel ? colors.primary + '0C' : colors.card, flex: 1, borderWidth: sel ? 2 : 1 }]}
              onPress={() => { setDir(d); setResult(null); }}>
              <MaterialCommunityIcons name={d === 'horizontal' ? 'flip-horizontal' : 'flip-vertical'} size={36} color={sel ? colors.primary : colors.mutedForeground} />
              <Text style={[styles.optTitle, { color: sel ? colors.primary : colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>{d === 'horizontal' ? 'Horizontal' : 'Vertical'}</Text>
              <Text style={[styles.optSub, { color: colors.mutedForeground }]}>{d === 'horizontal' ? 'Left ↔ Right' : 'Top ↕ Bottom'}</Text>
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
  optionRow: { flexDirection: 'row', gap: 12 },
  optCard: { padding: 16, borderRadius: 14, alignItems: 'center', gap: 8 },
  optTitle: { fontSize: 13 },
  optSub: { fontSize: 11 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
