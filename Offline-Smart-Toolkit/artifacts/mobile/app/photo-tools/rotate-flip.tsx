import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet } from 'react-native';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { rotateImage, flipImage, downloadImageWeb } from '@/services/imageProcessing';

export default function RotateFlipScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [totalRotation, setTotalRotation] = useState(0);
  const [flippedH, setFlippedH] = useState(false);
  const [flippedV, setFlippedV] = useState(false);

  const doRotate = async (deg: number) => {
    if (!uri) { setError('Select an image first.'); return; }
    setProcessing(true); setError(null);
    try {
      const src = result || uri;
      const out = await rotateImage(src, deg);
      setResult(out.uri);
      setTotalRotation(r => (r + deg + 360) % 360);
      setSuccess(`Rotated ${deg > 0 ? deg : 360 + deg}°`);
    } catch { setError('Rotation failed.'); }
    finally { setProcessing(false); }
  };

  const doFlip = async (dir: 'horizontal' | 'vertical') => {
    if (!uri) { setError('Select an image first.'); return; }
    setProcessing(true); setError(null);
    try {
      const src = result || uri;
      const out = await flipImage(src, dir);
      setResult(out.uri);
      dir === 'horizontal' ? setFlippedH(f => !f) : setFlippedV(f => !f);
      setSuccess(`Flipped ${dir}!`);
    } catch { setError('Flip failed.'); }
    finally { setProcessing(false); }
  };

  const btn = (label: string, onPress: () => void, active = false) => (
    <TouchableOpacity
      key={label}
      style={[styles.btn, {
        backgroundColor: active ? colors.primary + '14' : colors.card,
        borderColor: active ? colors.primary : colors.border,
        flex: 1,
      }]}
      onPress={onPress} activeOpacity={0.8}
    >
      <Text style={[styles.btnTxt, { color: active ? colors.primary : colors.foreground, fontFamily: 'Inter_500Medium' }]}>{label}</Text>
    </TouchableOpacity>
  );

  return (
    <ToolScaffold
      title="Rotate & Flip"
      processLabel="Apply"
      onProcess={() => {}}
      onDownload={result ? () => downloadImageWeb(result!, 'rotated.png') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); setTotalRotation(0); setFlippedH(false); setFlippedV(false); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />

      <Text style={[styles.sectionLabel, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Rotate</Text>
      <View style={styles.btnRow}>
        {btn('↺ Left 90°',  () => doRotate(-90))}
        {btn('↻ Right 90°', () => doRotate(90))}
        {btn('↕ 180°',      () => doRotate(180))}
      </View>

      <Text style={[styles.sectionLabel, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Flip</Text>
      <View style={styles.btnRow}>
        {btn('⇔ Horizontal', () => doFlip('horizontal'), flippedH)}
        {btn('⇕ Vertical',   () => doFlip('vertical'), flippedV)}
      </View>

      {(result || uri) && (
        <Image source={{ uri: result || uri! }} style={styles.preview} resizeMode="contain" />
      )}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  sectionLabel: { fontSize: 14, marginTop: 20, marginBottom: 10 },
  btnRow: { flexDirection: 'row', gap: 8 },
  btn: { paddingVertical: 12, borderRadius: 10, borderWidth: 1, alignItems: 'center' },
  btnTxt: { fontSize: 12 },
  preview: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
