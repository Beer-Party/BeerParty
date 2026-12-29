import SwiftUI
import Charts

/// The "Lobby Intoxication Graph" section of the lobby screen: the "2h / 5h /
/// All" control, one line per member, and the value under the finger after a
/// long press. Pinching shows less or more of the evening.
///
/// The section keeps what only the graph needs (the chosen timeframe, the
/// pinch, the point under the finger) to itself; the lobby screen hands it
/// the BAC values and the time. Which points are drawn is decided by
/// `BACGraphWindow`, which point a finger means by `BACGraphInspection`.
struct BACGraphSection: View {
  let snapshot: BacSnapshot
  /// The lobby screen's clock; it moves every 30 seconds.
  let now: Date

  @State private var selectedTimeframe: BACTimeframe = .all
  @State private var customVisibleDuration: TimeInterval?
  @State private var pinchStartDuration: TimeInterval?
  @State private var inspectedPoint: BACPoint?
  @State private var isInspectionActive = false

  var body: some View {
    let chartData = BACGraphWindow.displayData(
      snapshot: snapshot,
      now: now,
      timeframeDuration: selectedTimeframe.duration,
      customVisibleDuration: customVisibleDuration
    )
    // From all points of the evening, not only the visible ones: a line
    // keeps its colour and stroke when the window moves.
    let lines = BACLineStyles.lines(
      for: snapshot.points,
      colorCount: AeroTheme.chartPalette.count
    )
    let strokeByUserID = BACLineStyles.strokeByUserID(lines)

    Section("Lobby Intoxication Graph") {
      if snapshot.points.isEmpty {
        Text("No drinks recorded yet.")
          .foregroundStyle(.secondary)
      } else {
        AeroSegmentedControl<BACTimeframe>(
          title: "Timeframe",
          options: BACTimeframe.allCases.map { timeframe in
            AeroSegmentedControl<BACTimeframe>.Option(
              value: timeframe,
              label: timeframe.label,
              spokenLabel: timeframe.spokenLabel
            )
          },
          selection: $selectedTimeframe
        )
        .onChange(of: selectedTimeframe) { _, _ in
          customVisibleDuration = nil
          inspectedPoint = nil
          isInspectionActive = false
        }

        Chart(chartData.points) { point in
          LineMark(
            x: .value("Time", point.time),
            y: .value("BAC", point.bac),
            series: .value("Member", point.userId.uuidString)
          )
          .interpolationMethod(.catmullRom)
          .lineStyle(lineStroke(strokeByUserID[point.userId]))
          .foregroundStyle(by: .value("Member", point.label))

          if let rightLabelPoint = chartData.latestPointByMember[point.userId], rightLabelPoint.id == point.id {
            PointMark(
              x: .value("Time", point.time),
              y: .value("BAC", point.bac)
            )
            .foregroundStyle(by: .value("Member", point.label))
            .symbolSize(18)
            .annotation(position: .trailing, alignment: .leading) {
              Text(point.label)
                .font(.caption.bold())
                .lineLimit(1)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
          }

          if let inspectedPoint, inspectedPoint.id == point.id {
            PointMark(
              x: .value("Time", point.time),
              y: .value("BAC", point.bac)
            )
            .foregroundStyle(.primary)
            .symbol(.circle)
            .symbolSize(80)
          }
        }
        .chartXAxis {
          AxisMarks(values: .automatic(desiredCount: 5)) { value in
            AxisGridLine()
              .foregroundStyle(AeroTheme.chartGrid)
            AxisTick()
              .foregroundStyle(AeroTheme.chartGrid)
            AxisValueLabel(format: .dateTime.hour().minute(), centered: true)
              .foregroundStyle(AeroTheme.chartLabel)
          }
        }
        .chartYAxis {
          AxisMarks(position: .leading) { value in
            AxisGridLine()
              .foregroundStyle(AeroTheme.chartGrid)
            AxisValueLabel {
              // The scale itself stays in per mille; only the number
              // written next to a grid line is in the region's unit.
              if let bac = value.as(Double.self) {
                Text(
                  BACUnit.current.value(fromPerMille: bac),
                  format: .number.precision(.fractionLength(0...3))
                )
              }
            }
            .foregroundStyle(AeroTheme.chartLabel)
          }
        }
        .chartForegroundStyleScale(
          domain: lines.map(\.label),
          range: lines.map { AeroTheme.chartPalette[$0.style.colorIndex] }
        )
        .chartYScale(domain: 0...chartData.maxY)
        .chartXScale(domain: chartData.xDomain)
        .chartPlotStyle { plotArea in
          plotArea
            .padding(.trailing, 90)
            .background(AeroTheme.abyss.opacity(0.35), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .chartOverlay { proxy in
          GeometryReader { geometry in
            Rectangle()
              .fill(.clear)
              .contentShape(Rectangle())
              .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.25)
                  .sequenced(before: DragGesture(minimumDistance: 0))
                  .onChanged { value in
                    switch value {
                    case .first(true):
                      isInspectionActive = true
                    case .second(true, let drag):
                      guard let drag else { return }
                      isInspectionActive = true
                      updateInspectedPoint(
                        location: drag.location,
                        chartProxy: proxy,
                        geometry: geometry,
                        points: chartData.points,
                        maxY: chartData.maxY
                      )
                    default:
                      break
                    }
                  }
                  .onEnded { _ in
                    isInspectionActive = false
                    inspectedPoint = nil
                  }
              )
              .simultaneousGesture(
                MagnificationGesture()
                  .onChanged { scale in
                    guard let baseDuration = chartData.baseDuration else { return }
                    if pinchStartDuration == nil {
                      pinchStartDuration = chartData.visibleDuration
                    }

                    guard let startDuration = pinchStartDuration else { return }
                    customVisibleDuration = BACGraphWindow.pinchedDuration(
                      start: startDuration,
                      base: baseDuration,
                      scale: Double(scale)
                    )
                    inspectedPoint = nil
                    isInspectionActive = false
                  }
                  .onEnded { _ in
                    pinchStartDuration = nil
                  }
              )
          }
        }
        .frame(height: 320)
        .padding(.vertical, 8)

        if isInspectionActive, let inspectedPoint {
          HStack {
            Text(inspectedPoint.label)
              .font(.caption.bold())
            Spacer()
            Text("\(inspectedPoint.time, style: .time)")
              .font(.caption)
              .foregroundStyle(.secondary)
            Text(BACUnit.current.preciseText(fromPerMille: inspectedPoint.bac))
              .font(.caption.monospacedDigit())
          }
          .padding(.top, 4)
        }
      }
    }
  }

  // A line three points wide with round ends; dashed or dotted for a member
  // whose colour another line already has (`BACLineStyles`).
  private func lineStroke(_ stroke: BACLineStyle.Stroke?) -> StrokeStyle {
    StrokeStyle(
      lineWidth: 3,
      lineCap: .round,
      lineJoin: .round,
      dash: (stroke ?? .solid).dash
    )
  }

  private func updateInspectedPoint(
    location: CGPoint,
    chartProxy: ChartProxy,
    geometry: GeometryProxy,
    points: [BACPoint],
    maxY: Double
  ) {
    guard !points.isEmpty else {
      inspectedPoint = nil
      return
    }

    guard let plotFrame = chartProxy.plotFrame else {
      inspectedPoint = nil
      return
    }

    let plotRect = geometry[plotFrame]
    guard plotRect.contains(location) else {
      inspectedPoint = nil
      return
    }

    let xPosition = location.x - plotRect.origin.x
    let yPosition = location.y - plotRect.origin.y
    guard let hoveredTime: Date = chartProxy.value(atX: xPosition, as: Date.self) else {
      inspectedPoint = nil
      return
    }
    let hoveredBAC: Double? = chartProxy.value(atY: yPosition, as: Double.self)

    inspectedPoint = BACGraphInspection.nearestPoint(
      in: points,
      hoveredTime: hoveredTime,
      hoveredBAC: hoveredBAC,
      maxY: maxY
    )
  }
}
