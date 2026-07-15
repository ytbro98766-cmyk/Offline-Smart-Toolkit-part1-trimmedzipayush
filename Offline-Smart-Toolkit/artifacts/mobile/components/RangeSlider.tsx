import React from 'react';
import { View, Text, StyleSheet, Platform } from 'react-native';
import { useColors } from '@/hooks/useColors';

interface Props {
  label?: string;
  value: number;
  min?: number;
  max?: number;
  step?: number;
  onValueChange: (v: number) => void;
  color?: string;
  displayValue?: string;
}

export function RangeSlider({
  label, value, min = 0, max = 100, step = 1,
  onValueChange, color, displayValue,
}: Props) {
  const colors = useColors();
  const tint = color || colors.primary;

  if (Platform.OS === 'web') {
    return (
      <View style={styles.wrap}>
        {label && (
          <View style={styles.header}>
            <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_500Medium' }]}>{label}</Text>
            <Text style={[styles.val, { color: tint, fontFamily: 'Inter_700Bold' }]}>{displayValue ?? value}</Text>
          </View>
        )}
        {/* @ts-ignore - web-only input */}
        <input
          type="range"
          min={min}
          max={max}
          step={step}
          value={value}
          onChange={(e: any) => onValueChange(parseFloat(e.target.value))}
          style={{
            width: '100%',
            height: 4,
            accentColor: tint,
            cursor: 'pointer',
            marginVertical: 4,
          } as any}
        />
        <View style={styles.labels}>
          <Text style={[styles.minMax, { color: colors.mutedForeground }]}>{min}</Text>
          <Text style={[styles.minMax, { color: colors.mutedForeground }]}>{max}</Text>
        </View>
      </View>
    );
  }

  // Native fallback — simple preset-style buttons since native slider needs native module
  const steps = 5;
  const range = max - min;
  const marks = Array.from({ length: steps + 1 }, (_, i) => min + (range / steps) * i);

  return (
    <View style={styles.wrap}>
      {label && (
        <View style={styles.header}>
          <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_500Medium' }]}>{label}</Text>
          <Text style={[styles.val, { color: tint, fontFamily: 'Inter_700Bold' }]}>{displayValue ?? value}</Text>
        </View>
      )}
      <View style={styles.markRow}>
        {marks.map(m => {
          const rounded = parseFloat(m.toFixed(2));
          const isActive = Math.abs(value - rounded) < (range / steps / 2);
          return (
            <View key={rounded}
              style={[styles.markBtn, {
                backgroundColor: isActive ? tint : colors.muted,
                borderColor: isActive ? tint : colors.border,
              }]}
              // @ts-ignore
              onClick={() => onValueChange(rounded)}
              onTouchEnd={() => onValueChange(rounded)}
            >
              <Text style={{ color: isActive ? '#fff' : colors.foreground, fontSize: 10, fontFamily: 'Inter_400Regular' }}>
                {step < 1 ? rounded.toFixed(1) : Math.round(rounded)}
              </Text>
            </View>
          );
        })}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  wrap: { marginVertical: 4 },
  header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 6 },
  label: { fontSize: 13 },
  val: { fontSize: 13 },
  labels: { flexDirection: 'row', justifyContent: 'space-between', marginTop: 2 },
  minMax: { fontSize: 10 },
  markRow: { flexDirection: 'row', gap: 4, flexWrap: 'wrap', marginTop: 4 },
  markBtn: {
    paddingHorizontal: 10, paddingVertical: 7, borderRadius: 8, borderWidth: 1,
    alignItems: 'center', justifyContent: 'center',
  },
});
