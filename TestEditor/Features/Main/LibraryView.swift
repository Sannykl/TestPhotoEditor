//
//  LibraryView.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import SwiftUI

struct LibraryView: View {

    let isUploading: Bool
    let onUpload: () -> Void
    
    var body: some View {
        VStack {
            Text("Photo Editor")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Color.lightGrayColor)
            
            Spacer()
            
            Button(action: onUpload) {
                Label("Choose Image", systemImage: "photo.badge.plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(isUploading ? Color.darkGrayColor.opacity(0.2) : Color.darkGrayColor)
                    .padding(20)
                    .background(Color.grayColor)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay {
                          RoundedRectangle(cornerRadius: 10)
                              .strokeBorder(
                                  LinearGradient(
                                      colors: [
                                          .lightGrayColor,
                                          .grayColor
                                      ],
                                      startPoint: .top,
                                      endPoint: .bottom
                                  ),
                                  lineWidth: 2
                              )
                      }
            }
            .disabled(isUploading)
            .overlay {
                if isUploading {
                    ProgressView()
                        .foregroundStyle(Color.darkGrayColor)
                        .controlSize(.regular)
                }
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

#Preview("Library") {
    LibraryView(isUploading: true) {
        
    }
}

