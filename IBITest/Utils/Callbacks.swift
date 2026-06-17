//
//  Callbacks.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//

typealias EmptyCallback = () -> Void
typealias ValueProvider<T> = () -> T
typealias DualValueReceiver<T, Y> = (_: T, _: Y) -> Void
