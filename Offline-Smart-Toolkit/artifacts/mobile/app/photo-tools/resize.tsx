import React, { useState } from 'react';
import { View, Text, TextInput, TouchableOpacity, Image, StyleSheet, Switch } from 'react-native';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { resizeImage, downloadImageWeb } from '@/services/imageProcessing';

const PRESETS = [
  { label: 'Passport (413×531)',     w: 413,  h: 531  },
  { label: 'PAN Card (400×300)',     w: 400,  h: 300  },
  { label: 'Aadhaar (827×591)',      w: 827,  h: 591  },
  { label: 'Instagram (1080×1080)', w: 1080, h: 1080 },
  { label: 'Facebook Cover',        w: 851,  h: 315  },
  { label: 'YouTube Thumb',         w: 1280, h: 720  },
];

export default function ResizeScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [width, setWidth] = useState('800');
  const [height, setHeight] = useState('600');
  const [maintainRatio, setMaintainRatio] = useState(true);

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    const w = parseInt(width), h = parseInt(height);
    if (!w || !h) { setError('Enter valid dimensions.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await resizeImage(uri, w, h, maintainRatio);
      setResult(out.uri);
      setSuccess(`Resized to ${out.width}×${out.height}px!`);
    } catch { setError('Processing failed.'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Photo Resize"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'resized.jpg') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />

      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Preset Sizes</Text>
      <View style={styles.presetWrap}>
        {PRESETS.map(p => (
          <TouchableOpacity key={p.label}
            style={[styles.presetChip, { backgroundColor: colors.muted, borderColor: colors.border }]}
            onPress={() => { setWidth(String(p.w)); setHeight(String(p.h)); setResult(null); }}>
            <Text style={[styles.presetTxt, { color: colors.foreground, fontFamily: 'Inter_400Regular' }]}>{p.label}</Text>
          </TouchableOpacity>
        ))}
      </View>

      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Custom Dimensions</Text>
      <View style={styles.dimRow}>
        <View style={styles.dimField}>
          <Text style={[styles.dimLabel, { color: colors.mutedForeground }]}>Width (px)</Text>
          <TextInput value={width} onChangeText={v => { setWidth(v); setResult(null); }}
            keyboardType="numeric"
            style={[styles.input, { backgroundColor: colors.muted, color: colors.foreground, fontFamily: 'Inter_400Regular' }]} />
        </View>
        <Text style={[styles.cross, { color: colors.mutedForeground }]}>×</Text>
        <View style={styles.dimField}>
          <Text style={[styles.dimLabel, { color: colors.mutedForeground }]}>Height (px)</Text>
          <TextInput value={height} onChangeText={v => { setHeight(v); setResult(null); }}
            keyboardType="numeric"
            style={[styles.input, { backgroundColor: colors.muted, color: colors.foreground, fontFamily: 'Inter_400Regular' }]} />
        </View>
      </View>

      <View style={styles.switchRow}>
        <Switch value={maintainRatio} onValueChange={setMaintainRatio} thumbColor={maintainRatio ? colors.primary : '#ccc'} />
        <Text style={[styles.switchLabel, { color: colors.foreground, fontFamily: 'Inter_400Regular' }]}>Maintain aspect ratio</Text>
      </View>

      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  label: { fontSize: 14, marginTop: 20, marginBottom: 10 },
  presetWrap: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  presetChip: { paddingHorizontal: 12, paddingVertical: 6, borderRadius: 20, borderWidth: 1 },
  presetTxt: { fontSize: 11 },
  dimRow: { flexDirection: 'row', alignItems: 'flex-end', gap: 8 },
  dimField: { flex: 1 },
  dimLabel: { fontSize: 11, marginBottom: 4 },
  input: { borderRadius: 10, paddingHorizontal: 12, paddingVertical: 11, fontSize: 14 },
  cross: { fontSize: 18, paddingBottom: 10 },
  switchRow: { flexDirection: 'row', alignItems: 'center', gap: 10, marginTop: 12 },
  switchLabel: { fontSize: 13 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
