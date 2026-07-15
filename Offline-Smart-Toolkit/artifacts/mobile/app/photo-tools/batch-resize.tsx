import React, { useState } from 'react';
import { View, Text, TouchableOpacity, TextInput, Image, StyleSheet, ScrollView } from 'react-native';
import * as ImagePicker from 'expo-image-picker';
import { MaterialCommunityIcons } from '@expo/vector-icons';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { resizeImage, downloadImageWeb } from '@/services/imageProcessing';

export default function BatchResizeScreen() {
  const colors = useColors();
  const [uris, setUris] = useState<string[]>([]);
  const [results, setResults] = useState<string[]>([]);
  const [processing, setProcessing] = useState(false);
  const [progress, setProgress] = useState(0);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [width, setWidth] = useState('800');

  const pickImages = async () => {
    const res = await ImagePicker.launchImageLibraryAsync({ mediaTypes: ['images'], allowsMultipleSelection: true, quality: 1 });
    if (!res.canceled) setUris(res.assets.map(a => a.uri));
  };

  const process = async () => {
    if (!uris.length) { setError('Select at least one image.'); return; }
    const w = parseInt(width);
    if (!w) { setError('Enter valid width.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResults([]); setProgress(0);
    const outs: string[] = [];
    for (let i = 0; i < uris.length; i++) {
      const out = await resizeImage(uris[i], w, w, true);
      outs.push(out.uri);
      setProgress(Math.round(((i + 1) / uris.length) * 100));
    }
    setResults(outs);
    setSuccess(`${outs.length} image(s) resized! Tap each to download.`);
    setProcessing(false);
  };

  return (
    <ToolScaffold
      title="Batch Resize" processLabel={`Resize ${uris.length} Images`}
      onProcess={process}
      onReset={() => { setUris([]); setResults([]); setError(null); setSuccess(null); setProgress(0); }}
      processing={processing} hasResult={results.length > 0} errorMessage={error} successMessage={success}
    >
      <TouchableOpacity
        style={[styles.pickBtn, { backgroundColor: colors.muted, borderColor: colors.border }]}
        onPress={pickImages} activeOpacity={0.8}
      >
        <MaterialCommunityIcons name="image-multiple-outline" size={24} color={colors.primary} />
        <Text style={[styles.pickTxt, { color: colors.foreground, fontFamily: 'Inter_500Medium' }]}>
          {uris.length > 0 ? `${uris.length} image(s) selected` : 'Select Multiple Images'}
        </Text>
      </TouchableOpacity>

      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Target Width (px)</Text>
      <TextInput
        value={width} onChangeText={setWidth} keyboardType="numeric"
        style={[styles.input, { backgroundColor: colors.muted, color: colors.foreground }]}
        placeholder="e.g. 800"
        placeholderTextColor={colors.mutedForeground}
      />

      {processing && (
        <View style={styles.progressWrap}>
          <View style={[styles.progressBg, { backgroundColor: colors.muted }]}>
            <View style={[styles.progressFill, { backgroundColor: colors.primary, width: `${progress}%` as any }]} />
          </View>
          <Text style={[styles.progressTxt, { color: colors.mutedForeground }]}>{progress}% complete</Text>
        </View>
      )}

      {results.length > 0 && (
        <View style={styles.resultsWrap}>
          <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Results</Text>
          <ScrollView horizontal showsHorizontalScrollIndicator={false}>
            {results.map((r, i) => (
              <TouchableOpacity key={i} style={styles.thumbWrap} onPress={() => downloadImageWeb(r, `resized_${i + 1}.jpg`)}>
                <Image source={{ uri: r }} style={styles.thumb} />
                <Text style={[styles.thumbTxt, { color: colors.mutedForeground }]}>↓ {i + 1}</Text>
              </TouchableOpacity>
            ))}
          </ScrollView>
        </View>
      )}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  pickBtn: { flexDirection: 'row', alignItems: 'center', gap: 12, padding: 16, borderRadius: 12, borderWidth: 1.5, borderStyle: 'dashed' },
  pickTxt: { fontSize: 14 },
  label: { fontSize: 14, marginTop: 20, marginBottom: 10 },
  input: { borderRadius: 10, paddingHorizontal: 14, paddingVertical: 12, fontSize: 14 },
  progressWrap: { marginTop: 14, gap: 6 },
  progressBg: { height: 8, borderRadius: 4, overflow: 'hidden' },
  progressFill: { height: 8, borderRadius: 4 },
  progressTxt: { fontSize: 12 },
  resultsWrap: { marginTop: 4 },
  thumbWrap: { marginRight: 10, alignItems: 'center' },
  thumb: { width: 80, height: 80, borderRadius: 8 },
  thumbTxt: { fontSize: 11, marginTop: 4 },
});
