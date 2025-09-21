//
//  EventsView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/25/25.
//

import SwiftUI

struct EventsView: View {
    @StateObject private var viewModel = EventsViewModel()
    @State private var selectedDate = Date()
    @State private var selectedEvent: IslamicEvent?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    // Islamic Date Header
                    islamicDateHeader
                    
                    // Calendar View
                    calendarView
                    
                    // Events List
                    eventsListView
                }
            }
            .background(
                ThemeColors.adaptiveGradient
            )
            .navigationTitle("Islamic Calendar")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        withAnimation(.spring()) {
                            selectedDate = Date()
                            viewModel.loadEvents(for: Date())
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar.circle.fill")
                            Text("Today")
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(LinearGradient(
                                    colors: [.blue, .blue.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ))
                        )
                    }
                }
            }
        }
        .onAppear {
            viewModel.loadEvents(for: selectedDate)
        }
        .sheet(item: $selectedEvent) { event in
            EventDetailView(event: event)
        }
    }
    
    private var islamicDateHeader: some View {
        VStack(spacing: 12) {
            Text(viewModel.getIslamicDate(for: selectedDate))
                .font(.title.weight(.bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            
            Text(viewModel.getGregorianDate(for: selectedDate))
                .font(.subheadline.weight(.medium))
                .foregroundColor(ThemeColors.secondaryText)
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [Color.white, Color(.systemGray6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 2)
        )
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
    
    private var calendarView: some View {
        VStack(spacing: 20) {
            // Month Navigation
            HStack {
                Button(action: { withAnimation(.spring()) { previousMonth() } }) {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.title2)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .blue.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                
                Spacer()
                
                Text(viewModel.getCurrentMonthYear(for: selectedDate))
                    .font(.title2.weight(.bold))
                    .foregroundColor(ThemeColors.primaryText)
                
                Spacer()
                
                Button(action: { withAnimation(.spring()) { nextMonth() } }) {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.title2)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .blue.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .padding(.horizontal, 24)
            
            // Calendar Grid
            VStack(spacing: 12) {
                // Weekday headers
                HStack(spacing: 0) {
                    ForEach(["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"], id: \.self) { day in
                        Text(day)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(ThemeColors.secondaryText)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 24)
                
                // Calendar days
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                    ForEach(viewModel.getCalendarDays(for: selectedDate), id: \.self) { date in
                        CalendarDayView(
                            date: date,
                            selectedDate: selectedDate,
                            hasEvents: viewModel.hasEvents(for: date),
                            isCurrentMonth: viewModel.isInCurrentMonth(date: date, selectedMonth: selectedDate)
                        ) {
                            withAnimation(.spring(response: 0.3)) {
                                selectedDate = date
                                viewModel.loadEvents(for: date)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
            }
        }
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(ThemeColors.primaryBackground)
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        )
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }
    
    private var eventsListView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Events")
                    .font(.title2.weight(.bold))
                    .foregroundColor(ThemeColors.primaryText)
                
                Spacer()
                
                if !viewModel.events.isEmpty {
                    Text("\(viewModel.events.count) event\(viewModel.events.count == 1 ? "" : "s")")
                        .font(.caption.weight(.medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ))
                        )
                }
            }
            .padding(.horizontal, 24)
            
            if viewModel.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.blue)
                    Text("Loading events...")
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(ThemeColors.secondaryText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else if viewModel.events.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 60))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.gray.opacity(0.6), .gray.opacity(0.3)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    
                    VStack(spacing: 8) {
                        Text("No Events")
                            .font(.title2.weight(.bold))
                            .foregroundColor(ThemeColors.primaryText)
                        
                        Text("No Islamic events scheduled for this date")
                            .font(.subheadline)
                            .foregroundColor(ThemeColors.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .padding(.horizontal, 24)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.events) { event in
                        EventRowView(event: event) {
                            selectedEvent = event
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.top, 16)
        .padding(.bottom, 24)
    }
    
    private func previousMonth() {
        selectedDate = Calendar.current.date(byAdding: .month, value: -1, to: selectedDate) ?? selectedDate
        viewModel.loadEvents(for: selectedDate)
    }
    
    private func nextMonth() {
        selectedDate = Calendar.current.date(byAdding: .month, value: 1, to: selectedDate) ?? selectedDate
        viewModel.loadEvents(for: selectedDate)
    }
}

struct CalendarDayView: View {
    let date: Date
    let selectedDate: Date
    let hasEvents: Bool
    let isCurrentMonth: Bool
    let action: () -> Void
    
    private var isSelected: Bool {
        Calendar.current.isDate(date, inSameDayAs: selectedDate)
    }
    
    private var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text("\(Calendar.current.component(.day, from: date))")
                    .font(.subheadline.weight(isSelected || isToday ? .bold : .medium))
                    .foregroundColor(
                        isSelected ? .white :
                        isToday ? .blue :
                        isCurrentMonth ? ThemeColors.primaryText : ThemeColors.secondaryText
                    )
                
                if hasEvents {
                    Circle()
                        .fill(
                            isSelected ? 
                            LinearGradient(colors: [.white], startPoint: .top, endPoint: .bottom) :
                            LinearGradient(
                                colors: [.orange, .red],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 6, height: 6)
                } else {
                    Circle()
                        .fill(LinearGradient(colors: [.clear], startPoint: .top, endPoint: .bottom))
                        .frame(width: 6, height: 6)
                }
            }
            .frame(width: 44, height: 44)
            .background(
                Circle()
                    .fill(
                        isSelected ?
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ) :
                        LinearGradient(
                            colors: [.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(
                        color: isSelected ? .blue.opacity(0.3) : .clear,
                        radius: isSelected ? 4 : 0,
                        x: 0,
                        y: 2
                    )
            )
            .overlay(
                Circle()
                    .stroke(
                        isToday && !isSelected ?
                        LinearGradient(
                            colors: [.blue, .blue.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ) :
                        LinearGradient(colors: [Color.clear], startPoint: .top, endPoint: .bottom),
                        lineWidth: 2
                    )
            )
            .scaleEffect(isSelected ? 1.1 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!isCurrentMonth)
    }
}

struct EventRowView: View {
    let event: IslamicEvent
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Event Type Icon
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [event.color.opacity(0.2), event.color.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: event.iconName)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [event.color, event.color.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                
                // Event Info
                VStack(alignment: .leading, spacing: 6) {
                    Text(event.title)
                        .font(.headline.weight(.semibold))
                        .foregroundColor(ThemeColors.primaryText)
                        .lineLimit(1)
                    
                    if !event.description.isEmpty {
                        Text(event.description)
                            .font(.subheadline)
                            .foregroundColor(ThemeColors.secondaryText)
                            .lineLimit(2)
                    }
                    
                    HStack(spacing: 8) {
                        Text(event.type.rawValue.capitalized)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [event.color, event.color.opacity(0.8)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                        
                        if event.isHoliday {
                            Text("Holiday")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [.orange, .red],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                )
                        }
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.gray.opacity(0.3), .gray.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(ThemeColors.primaryBackground)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct EventDetailView: View {
    let event: IslamicEvent
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            ThemeColors.primaryBackground.ignoresSafeArea()
            
            VStack(spacing: 20) {
                // Header with close button
                HStack {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(.blue)
                    
                    Spacer()
                    
                    Text("Event Details")
                        .font(.title2.bold())
                    
                    Spacer()
                    
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .foregroundColor(.gray)
                    }
                }
                .padding()
                
                // Content
                VStack(alignment: .leading, spacing: 16) {
                    Text(event.title)
                        .font(.title.bold())
                        .foregroundColor(ThemeColors.primaryText)
                    
                    Text(event.description)
                        .font(.body)
                        .foregroundColor(ThemeColors.primaryText)
                    
                    Text(event.additionalInfo)
                        .font(.body)
                        .foregroundColor(ThemeColors.secondaryText)
                }
                .padding()
                
                Spacer()
            }
        }
    }
}

#Preview {
    EventsView()
}
